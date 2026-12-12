--!strict
-- Real MessagingService adapter (m4-spec 9.6). Best effort: failures are logged, never thrown.
local MessagingService = game:GetService("MessagingService")

local Bus = {}

function Bus.subscribe(topic: string, fn: (any) -> ())
	local ok, conn = pcall(function()
		return MessagingService:SubscribeAsync(topic, fn)
	end)
	if not ok then
		warn(`[bus] subscribe {topic} failed: {conn}`)
		return { Disconnect = function() end }
	end
	return conn
end

function Bus.publish(topic: string, message: any)
	local ok, err = pcall(function()
		MessagingService:PublishAsync(topic, message)
	end)
	if not ok then
		warn(`[bus] publish {topic} failed: {err}`)
	end
end

return Bus
