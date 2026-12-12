--!strict
local Clock = {}
function Clock.now(): number
	return os.time()
end
function Clock.clock(): number
	return os.clock()
end
function Clock.sleep(s: number)
	task.wait(s)
end
return Clock
