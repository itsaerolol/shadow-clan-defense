-- Every analytics name (m7-spec 15). Core/Telemetry is the only caller of Services.Analytics.
-- Limits (R28): 10 funnels, 5 currencies, 20 transaction types, 100 SKUs.
local T = {}

-- Onboarding, once per player. The step reached is flags.ob.
T.ONBOARDING = {
	"lobby_ready", "mission_open", "match_arrived", "first_place", "wave1_clear", "first_match_end",
	"first_win", "first_call", "squad_changed", "second_match", "first_order_claim", "day2_return",
}
T.ONBOARDING_STEP = {} :: { [string]: number }
for i, name in T.ONBOARDING do
	T.ONBOARDING_STEP[name] = i
end

T.FUNNELS = {
	match = { "depart", "arrive", "wave1", "first_lord_down", "final_wave", "won" },
	shop = { "market_open", "card_tap", "prompt_shown", "granted" },
}

T.CURRENCIES = { "koban", "iron", "marks" }

-- Transaction types: the Roblox enum names we use.
T.TRANSACTIONS = { "Gameplay", "TimedReward", "Shop", "Onboarding", "IAP" }

-- Fixed SKUs. train_<track>, look_<slot> and art_<id> are built from the data modules.
T.SKUS = { "match", "gift", "order", "level_up", "path", "welcome", "copy_refund", "oath", "call_1", "call_5", "forge" }

T.EVENTS = {
	"boost_lit", "oath_renewed", "train_bought", "banner_set", "order_reroll", "receipt_granted",
	"receipt_deferred", "receipt_unknown", "forged", "save_failing", "rank_bound",
}

return T
