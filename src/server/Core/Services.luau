--!strict
-- Every outside service, behind one table (m4-spec 6.5, m7-spec 14.4). Nothing outside Core
-- touches DataStoreService, TeleportService, MessagingService, IsFriendsWithAsync,
-- MarketplaceService, PolicyService, AnalyticsService or BadgeService.
--
-- Selection: a published game uses the real ones. Studio uses mocks, except Store when
-- Config.DEV.realStore is on (store Profiles_studio, never Profiles_v1). Travel and JoinData are
-- real in a published game, or in a Studio Lobby or Match build with Config.DEV.realTravel and
-- Config.PLACES set (Travel/init.luau reads Services.mock.travel).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Place = require(script.Parent.Place)

local studio = RunService:IsStudio()
local realStore = not studio or Config.DEV.realStore == true
local realRest = not studio
-- Studio test teleports (6.5 last row): the Lobby or Match build, the flag on, place ids set.
local idsSet = Config.PLACES.lobby ~= 0 and Config.PLACES.match ~= 0
local realTravel = not studio or (Config.DEV.realTravel == true and Place.role() ~= "Dev" and idsSet)

local Services = {}

Services.mock = { store = not realStore, rest = not realRest, travel = not realTravel }

if realStore then
	Services.Store = require(script.Parent.Real.Store).new(if studio then "Profiles_studio" else "Profiles_v1")
else
	Services.Store = require(script.Parent.Mock.Store).new("Profiles_mock")
end

Services.Clock = require(if realRest then script.Parent.Real.Clock else script.Parent.Mock.Clock)
Services.Bus = require(if realRest then script.Parent.Real.Bus else script.Parent.Mock.Bus)
Services.Social = require(if realRest then script.Parent.Real.Social else script.Parent.Mock.Social)
Services.JoinData = require(if realTravel then script.Parent.Real.JoinData else script.Parent.Mock.JoinData)

-- M7 (m7-spec 14.4).
Services.Market = require(if realRest then script.Parent.Real.Market else script.Parent.Mock.Market)
Services.Ordered = require(if realRest then script.Parent.Real.Ordered else script.Parent.Mock.Ordered)
Services.Analytics = require(if realRest then script.Parent.Real.Analytics else script.Parent.Mock.Analytics)
Services.Badges = require(if realRest then script.Parent.Real.Badges else script.Parent.Mock.Badges)
Services.Policy = require(if realRest then script.Parent.Real.Policy else script.Parent.Mock.Policy)
local MailStore = require(script.Parent.MailStore)
if realStore then
	Services.Mail = MailStore.new(require(script.Parent.Real.Store).new(if studio then "Mail_studio" else "Mail_v1"))
else
	Services.Mail = MailStore.new(require(script.Parent.Mock.Store).new("Mail_mock"))
end

-- The mock store module, for a second store or encode checks in tests.
Services.MockStore = require(script.Parent.Mock.Store)

return Services
