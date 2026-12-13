-- Plays the rows of Shared.Sounds (m3-spec 6.2). One call: Audio.play(name, pos?).
-- Two SoundGroups under SoundService, Music and SFX, each with a 0 to 10 volume step.
-- 12 pooled SFX voices (no Instance.new per play). Over a row's cap or the pool: skipped.
-- World sounds sit on pooled anchor parts: linear roll-off, 120 studs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sounds = require(ReplicatedStorage.Shared.Sounds)
local Config = require(ReplicatedStorage.Shared.Config)

local Audio = {}
Audio.MAX_VOICES = Config.PERF.sfxVoices
Audio.ROLL_OFF = Config.PERF.sfxRollOff
Audio.counts = {} -- [name] = plays started (test hook, m3-spec 8.6 A3)
Audio.onPlay = function(_name: string) end -- test hook

local groups = {}
for _, name in { "Music", "SFX" } do
	local g = SoundService:FindFirstChild(name) :: SoundGroup?
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = name
		g.Volume = 1
		g.Parent = SoundService
	end
	groups[name] = g
end
local steps = { Music = 10, SFX = 10 }

local folder = Instance.new("Folder")
folder.Name = "Audio"
folder.Parent = workspace

local HIDE = CFrame.new(0, -500, 0)

-- Voice: { sound, anchor (Part), busyUntil, name, token }
local voices = {}
for i = 1, Audio.MAX_VOICES do
	local anchor = Instance.new("Part")
	anchor.Name = `Voice{i}`
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = HIDE
	anchor.Parent = folder
	local sound = Instance.new("Sound")
	sound.SoundGroup = groups.SFX
	sound.RollOffMode = Enum.RollOffMode.Linear
	sound.RollOffMaxDistance = Audio.ROLL_OFF
	sound.RollOffMinDistance = 10
	sound.Parent = anchor
	-- A flat twin for non-positional rows (parented to SoundService plays everywhere).
	local flat = Instance.new("Sound")
	flat.SoundGroup = groups.SFX
	flat.Parent = SoundService
	voices[i] = { world = sound, flat = flat, anchor = anchor, busy = false, name = "", token = 0, sound = nil, at = 0 }
end

local lastPlay = {} -- [name] = { at, pitch } for rising rows

local function live(name: string): number
	local n = 0
	for _, v in voices do
		if v.busy and v.name == name then
			n += 1
		end
	end
	return n
end

-- A free voice, else (for key rows) the oldest voice playing a row without key.
local function freeVoice(key: boolean?)
	for _, v in voices do
		if not v.busy then
			return v
		end
	end
	if not key then
		return nil
	end
	local oldest = nil
	for _, v in voices do
		local row = Sounds[v.name]
		if not (row and row.key) and (not oldest or v.at < oldest.at) then
			oldest = v
		end
	end
	if oldest then
		oldest.token += 1 -- its pending release and fade no longer apply
		if oldest.sound then
			oldest.sound:Stop()
		end
		oldest.busy = false
	end
	return oldest
end

-- Voices playing now (for the A4 cap test).
function Audio.playing(): number
	local n = 0
	for _, v in voices do
		if v.busy then
			n += 1
		end
	end
	return n
end

local function release(v, token: number)
	if v.token ~= token then
		return
	end
	if v.sound then
		v.sound:Stop()
	end
	v.busy = false
	v.name = ""
	v.anchor.CFrame = HIDE
end

local function start(name: string, row, pos: Vector3?)
	if row.id == "" then
		return
	end
	if live(name) >= (row.voices or 2) then
		return
	end
	local v = freeVoice(row.key)
	if not v then
		return
	end
	v.token += 1
	local token = v.token
	v.busy = true
	v.name = name
	v.at = os.clock()
	local sound: Sound = if row.world and pos then v.world else v.flat
	v.sound = sound
	if row.world and pos then
		v.anchor.CFrame = CFrame.new(pos)
	end
	local pitch = row.pitch[1] + math.random() * (row.pitch[2] - row.pitch[1])
	if row.rise then
		local now = os.clock()
		local last = lastPlay[name]
		if last and now - last.at <= row.rise.window then
			pitch = math.min(row.rise.cap, last.pitch + row.rise.step)
		else
			pitch = 1
		end
		lastPlay[name] = { at = now, pitch = pitch }
	end
	sound.SoundId = row.id
	sound.Volume = row.volume
	sound.PlaybackSpeed = pitch
	sound.Looped = false
	sound.TimePosition = 0
	sound:Play()
	Audio.counts[name] = (Audio.counts[name] or 0) + 1
	Audio.onPlay(name)
	local length = if row.stop then row.stop else (if sound.TimeLength > 0 then sound.TimeLength / pitch else 2)
	if row.stop then
		local fade = row.fade or 0.06
		task.delay(math.max(0, row.stop - fade), function()
			if v.token == token then
				TweenService:Create(sound, TweenInfo.new(fade), { Volume = 0 }):Play()
			end
		end)
	end
	task.delay(length + 0.02, release, v, token)
end

-- Plays a row by name, at pos for world rows. Layered and repeated rows follow it.
function Audio.play(name: string, pos: Vector3?)
	local row = Sounds[name]
	if not row or row.loop then
		return
	end
	local function go()
		start(name, row, pos)
		if row.again then
			task.delay(row.again, start, name, row, pos)
		end
	end
	if row.delay and row.delay > 0 then
		task.delay(row.delay, go)
	else
		go()
	end
	if row.layer then
		Audio.play(row.layer, pos)
	end
end

-- Loops (gate low HP, ambience): one Sound each, on or off.
local loops = {}
function Audio.loop(name: string, on: boolean)
	local row = Sounds[name]
	if not row or row.id == "" then
		return
	end
	local sound = loops[name]
	if on then
		if not sound then
			sound = Instance.new("Sound")
			sound.Name = name
			sound.SoundId = row.id
			sound.Looped = true
			sound.Volume = row.volume
			sound.SoundGroup = groups[row.group] or groups.SFX
			if row.region then
				sound.PlaybackRegionsEnabled = true
				sound.LoopRegion = NumberRange.new(row.region[1], row.region[2])
			end
			sound.Parent = SoundService
			loops[name] = sound
		end
		if not sound.IsPlaying then
			sound:Play()
			Audio.counts[name] = (Audio.counts[name] or 0) + 1
			Audio.onPlay(name)
		end
	elseif sound and sound.IsPlaying then
		sound:Stop()
	end
end

-- Music: one track at a time, 0.5 s crossfade. nil stops the music.
local music = {} -- [name] = Sound
local current: string? = nil
function Audio.music(name: string?)
	if name == current then
		return
	end
	local fade = TweenInfo.new(0.5)
	if current and music[current] then
		local old = music[current]
		TweenService:Create(old, fade, { Volume = 0 }):Play()
		task.delay(0.5, function()
			if current ~= old.Name then
				old:Stop()
			end
		end)
	end
	current = name
	local row = name and Sounds[name]
	if not row or row.id == "" then
		return
	end
	local sound = music[name]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = row.id
		sound.Looped = true
		sound.SoundGroup = groups.Music
		sound.Parent = SoundService
		music[name] = sound
	end
	sound.Volume = 0
	sound:Play()
	TweenService:Create(sound, fade, { Volume = row.volume }):Play()
	Audio.counts[name] = (Audio.counts[name] or 0) + 1
	Audio.onPlay(name)
end

-- Settings sliders: 0 to 10 steps per group (10 is full).
function Audio.setStep(group: string, step: number)
	local g = groups[group]
	if not g then
		return
	end
	step = math.clamp(math.floor(step + 0.5), 0, 10)
	steps[group] = step
	g.Volume = step / 10
end

function Audio.step(group: string): number
	return steps[group] or 10
end

function Audio.group(name: string): SoundGroup?
	return groups[name]
end

return Audio
