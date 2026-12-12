--!strict
-- Player-facing words for M4 (m4-spec 4.4, 5.4, 6.3, 6.4, 8, 9.5). Ours. One place so the
-- wording stays consistent. `tip.1` to `tip.n` are the curtain tips (8).
return {
	-- Kicks (6.3, 6.4)
	["kick.updated"] = "Shadow Clan Defense was updated. Please rejoin.",
	["kick.unreadable"] = "Your clan data could not be read. Support code P-%s.",
	["kick.lost"] = "Your clan data was opened on another server.",
	["kick.loadTimeout"] = "Your clan data took too long to load. Please rejoin.",
	-- Save state pill (6.4)
	["save.failing"] = "Saving is delayed. Your progress is safe on this server.",
	-- Party refusals (4.4, 5.5)
	["party.full"] = "Party is full",
	["party.friends"] = "Friends only",
	["party.leaving"] = "This party is leaving",
	["party.travelFailed"] = "Couldn't reach the mission. Try again.",
	["party.passInUse"] = "The pass is in use",
	["party.notOpen"] = "Missions are not open yet",
	["party.leaderPassed"] = "%s leads the party now",
	["travel.refused"] = "That match is closed",
	["travel.lowered"] = "Playing on %s",
	["party.together"] = "Your party is together. Press DEPLOY to go again.",
	["party.invited"] = "%s invites you. %s, %s",
	-- Match (7, 9)
	["match.diffDropped"] = "The mission runs on %s",
	["welcome.cleared"] = "%s cleared  +%d",
	["welcome.lost"] = "%s  +%d",
	["clan.levelUp"] = "Clan Level %d",
	-- Curtain (8)
	["curtain.loading"] = "Loading...",
	["curtain.still"] = "Still travelling...",
	["curtain.return"] = "RETURN TO HOLD",
	["tip.1"] = "Fire beats Wind. Wind beats Earth. Earth beats Water. Water beats Fire.",
	["tip.2"] = "Fortifying a gate also heals it.",
	["tip.3"] = "Units never fall. Gates do.",
	["tip.4"] = "Friends in your party raise your koban.",
	["tip.5"] = "A unit only earns XP if you deploy it.",
} :: { [string]: string }
