--!strict
-- Mock clock (m4-spec 6.5): real time plus an offset. advance(s) jumps it. setScale(k) makes
-- Clock.sleep(s) wait s / k real seconds while the clock still moves s, so a 40 s lock test
-- runs in 2 s at scale 20.
local Clock = { offset = 0, scale = 1 }

function Clock.now(): number
	return os.time() + Clock.offset
end

function Clock.clock(): number
	return os.clock() + Clock.offset
end

function Clock.sleep(s: number)
	local real = s / Clock.scale
	task.wait(real)
	Clock.offset += s - real
end

function Clock.advance(s: number)
	Clock.offset += s
end

function Clock.setScale(k: number)
	Clock.scale = math.max(1, k)
end

function Clock.reset()
	Clock.offset, Clock.scale = 0, 1
end

return Clock
