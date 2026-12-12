--!strict
-- Client side of the scene switch (m4-spec 3.4). Scene.when("Match", start, stop) runs start
-- when the local player's `Scene` attribute becomes that scene and stop when it leaves it.
-- In the published places this runs once. In Dev one client can move between scenes.
local Players = game:GetService("Players")

local Scene = {}

function Scene.current(): string?
	return Players.LocalPlayer:GetAttribute("Scene")
end

function Scene.when(name: string, start: () -> (), stop: (() -> ())?)
	local on = false
	local function check()
		local now = Scene.current() == name
		if now and not on then
			on = true
			task.spawn(start)
		elseif on and not now then
			on = false
			if stop then
				task.spawn(stop)
			end
		end
	end
	Players.LocalPlayer:GetAttributeChangedSignal("Scene"):Connect(check)
	check()
end

return Scene
