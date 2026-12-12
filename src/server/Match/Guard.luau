-- Re-export (m4-spec 3.2): Guard lives in Core. The match's roster answers who a caller is.
local Guard = require(script.Parent.Parent.Core.Guard)
local Roster = require(script.Parent.Roster)
Guard.roster.userId = Roster.userId
Guard.roster.has = Roster.has
return Guard
