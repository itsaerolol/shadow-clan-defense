--!strict
-- Mock MessagingService (m4-spec 6.5, 9.6): topics delivered to every subscriber, a frame later,
-- best effort. drop(true) loses every message (the take-over path still has to work).
local Bus = { dropping = false, sent = 0, delivered = 0 }
local subs: { [string]: { (any) -> () } } = {}

function Bus.subscribe(topic: string, fn: (any) -> ())
	subs[topic] = subs[topic] or {}
	table.insert(subs[topic], fn)
	return {
		Disconnect = function()
			local list = subs[topic]
			local i = table.find(list, fn)
			if i then
				table.remove(list, i)
			end
		end,
	}
end

function Bus.publish(topic: string, message: any)
	Bus.sent += 1
	if Bus.dropping then
		return
	end
	for _, fn in table.clone(subs[topic] or {}) do
		Bus.delivered += 1
		task.spawn(fn, { Data = message, Sent = os.time() })
	end
end

function Bus.drop(on: boolean)
	Bus.dropping = on
end

function Bus.reset()
	Bus.dropping, Bus.sent, Bus.delivered = false, 0, 0
end

return Bus
