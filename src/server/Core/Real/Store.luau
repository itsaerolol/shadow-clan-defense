--!strict
-- Real data store adapter (m4-spec 6.2, 6.5). Same interface as Mock/Store. Selected only in a
-- published game, or in Studio with Config.DEV.realStore and API access on (store Profiles_studio).
local DataStoreService = game:GetService("DataStoreService")

local MockStore = require(script.Parent.Parent.Mock.Store)

local Store = {}
Store.__index = Store

function Store.new(name: string)
	local self = setmetatable({}, Store)
	self.name = name
	self.ds = DataStoreService:GetDataStore(name)
	return self
end

Store.encode = MockStore.encode -- same refusals before a value leaves the server

function Store:UpdateAsync(key: string, transform: (any, any) -> any, userIds: { number }?): (any, any)
	return self.ds:UpdateAsync(key, function(old, keyInfo)
		local new = transform(old, keyInfo)
		if new == nil then
			return nil
		end
		Store.encode(new) -- errors inside the transform cancel the write
		return new, userIds
	end)
end

function Store:GetAsync(key: string): any
	return self.ds:GetAsync(key)
end

function Store:GetRequestBudget(): number
	return DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync)
end

return Store
