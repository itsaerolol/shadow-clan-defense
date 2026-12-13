--!strict
-- The mail data store (m7-spec 9.3): key User_<id>, an array of { id, kind, payload, t }, at most
-- 20, newest last. Built on a store object (Real/Store or Mock/Store). Every call may throw.
local MailStore = {}
MailStore.__index = MailStore
MailStore.CAP = 20

function MailStore.new(store: any)
	return setmetatable({ store = store }, MailStore)
end

local function key(userId: number): string
	return `User_{userId}`
end

function MailStore.read(self: any, userId: number): { any }
	return self.store:GetAsync(key(userId)) or {}
end

-- Adds one item unless its id is already there. A full box drops its oldest.
function MailStore.add(self: any, userId: number, item: any)
	self.store:UpdateAsync(key(userId), function(old)
		local list = old or {}
		for _, x in list do
			if x.id == item.id then
				return nil
			end
		end
		table.insert(list, item)
		while #list > MailStore.CAP do
			table.remove(list, 1)
		end
		return list
	end, { userId })
end

-- ids: [mailId] = true.
function MailStore.remove(self: any, userId: number, ids: { [string]: boolean })
	self.store:UpdateAsync(key(userId), function(old)
		if not old then
			return nil
		end
		local out = {}
		for _, x in old do
			if not ids[x.id] then
				table.insert(out, x)
			end
		end
		return out
	end, { userId })
end

-- Test extra (the mock store only).
function MailStore.seed(self: any, userId: number, items: { any })
	self.store:seed(key(userId), items)
end

return MailStore
