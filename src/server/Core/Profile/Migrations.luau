--!strict
-- Migrations (m4-spec 6.6): entry n turns version n into n + 1. Pure functions on a plain table:
-- no services, no time. They may move or convert fields; they never delete player value.
local Migrations: { [number]: (any) -> any } = {}

-- 0 -> 1. Version 0 is the test fixture shape (P8): `coins` at the top, no `clan`.
-- Coins move into wallet.koban and lifetime.koban; reconcile fills the rest.
Migrations[0] = function(d: any): any
	if type(d.coins) == "number" then
		d.wallet = if type(d.wallet) == "table" then d.wallet else {}
		d.lifetime = if type(d.lifetime) == "table" then d.lifetime else {}
		d.wallet.koban = (d.wallet.koban or 0) + d.coins
		d.lifetime.koban = math.max(d.lifetime.koban or 0, d.wallet.koban)
		d.coins = nil
	end
	return d
end

return Migrations
