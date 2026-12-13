--!strict
-- Profile schema version 1 (m4-spec 6.8): the full shape through M7. Fields for later
-- milestones exist with their default and nothing writes them until then.
-- Rules (6.6): only add; never rename or reuse; maps keyed by string ids; arrays dense, empty
-- slots are ""; nothing derived is stored; level + xp into it; unknown keys survive.
local Clan = require(game:GetService("ReplicatedStorage").Shared.Clan)

local Template = {}

Template.VERSION = 1
Template.START_KOBAN = 200 -- Aether starts a new player at 200 (R1)

local function fresh()
	return {
		meta = {
			created = 0, lastSeen = 0, prevSeen = 0, playSeconds = 0, sessions = 0,
			lastPlace = "", lastBuild = "",
		},
		wallet = { koban = Template.START_KOBAN }, -- [currencyId] = whole number
		lifetime = { koban = Template.START_KOBAN }, -- [currencyId] = total ever earned
		clan = {
			level = 1, xp = 0, totalXp = 0,
			prestige = 0, -- M7
			marks = 0, -- M7
			unlocks = {}, -- M7: [unlockId] = true
			name = "", crest = "", -- M7
		},
		units = {
			nextUid = 5,
			cap = 60, -- roster size, M5
			owned = { -- [uid] = unit instance
				-- M5: stars 0 to 5 and copies toward the next star (m5-spec 5). One instance per unit id.
				u1 = { id = "kaen", level = 1, xp = 0, got = 0, src = "starter", stars = 0, copies = 0 },
				u2 = { id = "soyo", level = 1, xp = 0, got = 0, src = "starter", stars = 0, copies = 0 },
				u3 = { id = "iwao", level = 1, xp = 0, got = 0, src = "starter", stars = 0, copies = 0 },
				u4 = { id = "shizuku", level = 1, xp = 0, got = 0, src = "starter", stars = 0, copies = 0 },
			},
			seen = { kaen = true, soyo = true, iwao = true, shizuku = true }, -- M5
		},
		loadout = {
			slots = { "u1", "u2", "u3", "u4", "" }, -- 5 hotbar slots, "" is empty
			presets = {}, -- M5, cap 5
		},
		progress = {
			maps = {}, -- [mapId][difficultyId] = { wins, losses, bestWave, bestTime, firstWin }
			stats = {}, -- [statId] = number
			weekly = { week = 0, honor = 0 }, -- M7
			endless = { best = 0 }, -- EN-2: most waves cleared in one Endless run
			lb = {}, -- M7: [boardId] = last value sent
		},
		items = { stacks = {}, gear = {}, nextUid = 1 }, -- M6
		-- Gates (gate-system-spec 8): one instance per gate id, copies fold into stars. log as
		-- recruit.log. Gate calls count their own guarantees.
		gates = {
			nextUid = 2,
			owned = { g1 = { id = "clan_gate", grade = 1, got = 0, src = "starter", stars = 0, copies = 0 } },
			seen = { clan_gate = true },
			rack = { "g1", "", "" },
			posts = 2,
			pulls = 0,
			pity = { oath = 0, legend = 0 },
			log = {},
		},
		upgrades = {}, -- M7
		quests = { -- M7
			daily = { day = 0, list = {}, rerolls = 0, bonus = false }, -- cap 10, rows { id, n, done, claimed }
			weekly = { week = 0, list = {}, rerolls = 0, bonus = false },
			story = {},
			gift = { day = 0, streak = 0, claimedDay = 0 },
		},
		-- M5 (m5-spec 5): pity keyed by guarantee track, never by scroll (M5-20). log: newest last,
		-- cap 20, entries { t, id, r, k } (time, unit id, rarity, kind new | copy | star | koban).
		recruit = { pulls = 0, pity = { oath = 0, legend = 0 }, log = {} },
		shop = { -- M7, placeholder ids only (A2)
			passes = {}, boosts = {}, -- boosts[id] = { ["until"] = server seconds, charges = n }
			spent = 0, -- receipts granted
			receipts = {}, -- cap 100
			cosmetics = { owned = {}, equipped = {} },
		},
		social = {
			referredBy = 0, -- M7
			referrals = 0, -- M7: paid referrals, at most 5
			partyInvites = "Friends", -- Everyone | Friends | Nobody
		},
		settings = { autoSkip = false }, -- [key] = value; the other keys default in client Prefs
		flags = {}, -- [flagId] = true or number
		ledger = {
			matches = {}, -- match ids already rewarded, newest last, cap 20
			mail = {}, -- M7: mail ids already taken, newest last, cap 50
			-- oath = { t, level, marks, ranks } the last renewal, absent until the first
			-- last = { ... } the last reward summary, absent until the first match
		},
		inbox = {}, -- cap 50, M7: rows { id, kind, payload = bundle, t }
		rejoin = {}, -- QL-1 (Core/Rejoin): { server, ticket, at } or empty
	}
end

function Template.new(): any
	local d = fresh()
	Clan.sync(d) -- the level 1 unlocks
	return d
end

-- Caps written next to lists that could grow forever (rule 11).
Template.CAPS = { presets = 5, receipts = 100, inbox = 50, dailyList = 10, recruitLog = 20, mail = 50, gateLog = 20 }

return Template
