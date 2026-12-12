--!strict
-- Omens (m6-spec 7.3): fixed rules per map and difficulty (Maps.omens), shown before departure.
-- Never random, never picked. Numbers are tunables (11.7 dials).
export type Omen = { id: string, name: string, line: string }

local O = {}

O.byId = {
	-- Gaki, Kakeri and Tobi move faster.
	swift = { id = "swift", name = "Swift", line = "Small oni run faster.", speed = 1.15, types = { gaki = true, kakeri = true, tobi = true } },
	-- Every gate hit deals more.
	siege = { id = "siege", name = "Siege", line = "Oni hit gates harder.", gateHit = 1.5 },
	-- An oni untouched for `after` seconds heals a share of its max HP per second. Shells are not healed.
	mending = { id = "mending", name = "Mending", line = "Oni left alone heal.", after = 3.0, perSecond = 0.02, bossPerSecond = 0.005 },
	-- Dozan, Kanabo and bosses spawn with a shell of a share of their max HP. It does not regrow.
	-- Uzu keeps his own shell and gains nothing.
	ironhide = { id = "ironhide", name = "Ironhide", line = "Big oni wear a shell.", shell = 0.2, types = { dozan = true, kanabo = true, boss = true } },
} :: { [string]: any }

O.order = { "swift", "siege", "mending", "ironhide" }

function O.get(id: any): any
	if type(id) ~= "string" then
		return nil
	end
	return O.byId[id]
end

return O
