--!strict
-- In-memory data store that fails the way the real one does (m4-spec 6.5), so the save tests
-- prove something. One instance per Play session: Stop clears it (spec 11.1).
--
-- Interface (shared with Real/Store): UpdateAsync(key, transform, userIds?) -> (value, info),
-- GetAsync(key), GetRequestBudget() -> number.
-- Test extras: seed(key, value), dump(key), failNext(n, code), setLatency(s), setBudget(n?),
-- setPlayers(n), stats.
local HttpService = game:GetService("HttpService")

local MAX_CHARS = 4194304 -- per key (R16)

local Store = {}
Store.__index = Store

-- Why a value cannot be stored, or nil. Mirrors the real store's refusals: NaN and infinities,
-- Instances, functions, mixed tables, sparse arrays, non-string non-index keys, cycles.
local function bad(v: any, seen: { [any]: boolean }, path: string): string?
	local t = typeof(v)
	if t == "nil" or t == "boolean" or t == "string" then
		return nil
	elseif t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			return `{path}: number not finite`
		end
		return nil
	elseif t == "table" then
		if seen[v] then
			return `{path}: cycle`
		end
		seen[v] = true
		local n, count, strKeys, numKeys = #v, 0, 0, 0
		for k, child in v do
			count += 1
			if type(k) == "string" then
				strKeys += 1
			elseif type(k) == "number" then
				numKeys += 1
				if k ~= math.floor(k) or k < 1 or k > n then
					return `{path}: sparse array or bad index {k}`
				end
			else
				return `{path}: key of type {typeof(k)}`
			end
			local why = bad(child, seen, `{path}.{tostring(k)}`)
			if why then
				return why
			end
		end
		if strKeys > 0 and numKeys > 0 then
			return `{path}: mixed table`
		end
		seen[v] = nil
		return nil
	end
	return `{path}: {t} cannot be stored`
end

function Store.new(name: string?)
	local self = setmetatable({}, Store)
	self.name = name or "Mock"
	self.data = {} :: { [string]: string } -- key -> JSON text, as the real store keeps it
	self.versions = {} :: { [string]: number }
	self.fail = { n = 0, code = "" }
	self.latency = 0
	self.keyLatency = {} :: { [string]: number }
	self.budgetOverride = nil :: number?
	self.players = 1
	self.window = { start = os.clock(), used = 0 }
	self.inFlight = {} :: { [string]: number }
	self.stats = { requests = 0, writes = 0, cancels = 0, failures = 0, maxInFlight = 0, rejects = 0, lastReject = "" }
	return self
end

local function decode(text: string?): any
	if text == nil then
		return nil
	end
	return HttpService:JSONDecode(text)
end

-- Encodes for storage, or errors with the reason the real store would give.
function Store.encode(value: any): string
	local why = bad(value, {}, "value")
	if why then
		error(`104: Cannot store value in data store ({why})`, 0)
	end
	local text = HttpService:JSONEncode(value)
	if #text > MAX_CHARS then
		error(`105: Serialized value exceeds 4MB limit ({#text} characters)`, 0)
	end
	return text
end

function Store:GetRequestBudget(): number
	if self.budgetOverride then
		return self.budgetOverride
	end
	local now = os.clock()
	if now - self.window.start >= 60 then
		self.window = { start = now, used = 0 }
	end
	return math.max(0, 60 + self.players * 40 - self.window.used)
end

function Store:_begin(key: string)
	self.stats.requests += 1
	if self.budgetOverride then
		self.budgetOverride = math.max(0, self.budgetOverride - 1)
	else
		self:GetRequestBudget()
		self.window.used += 1
	end
	self.inFlight[key] = (self.inFlight[key] or 0) + 1
	self.stats.maxInFlight = math.max(self.stats.maxInFlight, self.inFlight[key])
	local wait = self.keyLatency[key] or self.latency
	if wait > 0 then
		task.wait(wait)
	end
end

function Store:_end(key: string)
	self.inFlight[key] = (self.inFlight[key] or 1) - 1
end

function Store:_maybeFail(key: string)
	if self.fail.n > 0 and (self.fail.key == nil or self.fail.key == key) then
		self.fail.n -= 1
		self.stats.failures += 1
		self:_end(key)
		error(`{self.fail.code}: mock failure`, 0)
	end
end

-- transform(old) returns the new value, or nil to cancel (no write). Returns (value, info).
function Store:UpdateAsync(key: string, transform: (any, any) -> any, _userIds: { number }?): (any, any)
	self:_begin(key)
	self:_maybeFail(key)
	local old = decode(self.data[key])
	local ok, new = pcall(transform, old, { Version = self.versions[key] })
	if not ok then
		self:_end(key)
		error(new, 0)
	end
	if new == nil then
		self.stats.cancels += 1
		self:_end(key)
		return old, nil
	end
	local okEnc, text = pcall(Store.encode, new)
	if not okEnc then
		self.stats.rejects += 1
		self.stats.lastReject = tostring(text)
		self:_end(key)
		error(text, 0)
	end
	self.data[key] = text
	self.versions[key] = (self.versions[key] or 0) + 1
	self.stats.writes += 1
	self:_end(key)
	return decode(text), { Version = self.versions[key] }
end

function Store:GetAsync(key: string): any
	self:_begin(key)
	self:_maybeFail(key)
	self:_end(key)
	return decode(self.data[key])
end

-- Test extras.
function Store:seed(key: string, value: any)
	if value == nil then
		self.data[key] = nil
		return
	end
	self.data[key] = HttpService:JSONEncode(value) -- seeds may be broken on purpose: no checks
end

function Store:dump(key: string): any
	return decode(self.data[key])
end

-- The next n calls fail; with key, only calls on that key (other profiles' autosaves pass).
function Store:failNext(n: number, code: string?, key: string?)
	self.fail = { n = n, code = code or "502", key = key }
end

function Store:setLatency(s: number)
	self.latency = s
end

-- One key slower than the rest (a late arrival, review R6). nil clears it.
function Store:setKeyLatency(key: string, s: number?)
	self.keyLatency[key] = s
end

function Store:setBudget(n: number?)
	self.budgetOverride = n
end

function Store:setPlayers(n: number)
	self.players = n
end

function Store:reset()
	table.clear(self.data)
	table.clear(self.versions)
	self.fail = { n = 0, code = "" }
	self.latency = 0
	table.clear(self.keyLatency)
	self.budgetOverride = nil
	self.stats = { requests = 0, writes = 0, cancels = 0, failures = 0, maxInFlight = 0, rejects = 0, lastReject = "" }
end

return Store
