-- Early call (m2-spec 7.5, 9.3): coins for calling the next wave while oni are still alive.
-- One rule for the server (pays) and the vote card (shows), so the two never differ.
local Config = require(script.Parent.Config)

local EarlyCall = {}

-- Coins before the co-op share: 1 per full second left, capped.
function EarlyCall.gross(secondsLeft: number): number
	local cfg = Config.EARLY_CALL
	return math.min(cfg.max, math.floor(math.max(0, secondsLeft)) * cfg.perSecond)
end

-- What each player gets in a team of `size`: the bonus share, rounded down.
-- Matches Economy.award with no carried remainder.
function EarlyCall.each(secondsLeft: number, size: number): number
	local share = math.floor(Config.COOP.bonusShare[math.clamp(size, 1, Config.MAX_TEAM)] * 100 + 0.5)
	return EarlyCall.gross(secondsLeft) * share // 100
end

return EarlyCall
