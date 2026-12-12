--!strict
-- Every outside service, behind one table (m4-spec 6.5). Nothing outside Core touches
-- DataStoreService, TeleportService, MessagingService or IsFriendsWithAsync.
--
-- Selection: a published game uses the real ones. Studio uses mocks, except Store when
-- Config.DEV.realStore is on (store Profiles_studio, never Profiles_v1). Travel arrives in S12/S13.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local studio = RunService:IsStudio()
local realStore = not studio or Config.DEV.realStore == true
local realRest = not studio

local Services = {}

Services.mock = { store = not realStore, rest = not realRest }

if realStore then
	Services.Store = require(script.Parent.Real.Store).new(if studio then "Profiles_studio" else "Profiles_v1")
else
	Services.Store = require(script.Parent.Mock.Store).new("Profiles_mock")
end

Services.Clock = require(if realRest then script.Parent.Real.Clock else script.Parent.Mock.Clock)
Services.Bus = require(if realRest then script.Parent.Real.Bus else script.Parent.Mock.Bus)
Services.Social = require(if realRest then script.Parent.Real.Social else script.Parent.Mock.Social)
Services.JoinData = require(if realRest then script.Parent.Real.JoinData else script.Parent.Mock.JoinData)

-- The mock store module, for a second store or encode checks in tests.
Services.MockStore = require(script.Parent.Mock.Store)

return Services
