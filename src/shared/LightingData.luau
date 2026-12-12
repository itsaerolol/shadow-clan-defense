-- Lighting, Atmosphere, Sky, Clouds and post effects per map (art-direction 2.2, m3-spec 4.4).
-- Applied on the server at load by MapArt.applyLighting. Values are S: tune with gap.py.
local C = Color3.fromRGB

return {
	map1 = {
		lighting = {
			ClockTime = 14.5,
			GeographicLatitude = 35,
			Brightness = 3.0,
			ExposureCompensation = -0.12, -- gap.py pass 3: 0.15 gave lum 0.606 (cap 0.574)
			Ambient = C(70, 82, 110),
			OutdoorAmbient = C(140, 152, 180),
			ColorShift_Top = C(255, 244, 214),
			ColorShift_Bottom = C(96, 120, 170),
			EnvironmentDiffuseScale = 1.0,
			EnvironmentSpecularScale = 0.3,
			ShadowSoftness = 0.25,
			GlobalShadows = true,
		},
		-- Not settable from game scripts (art-direction 2.2); tried from the Studio MCP, else an owner task.
		style = { LightingStyle = "Realistic", PrioritizeLightingQuality = true },
		atmosphere = {
			Density = 0.27,
			Offset = 0.25,
			Color = C(198, 214, 240),
			Decay = C(110, 136, 178),
			Glare = 0.2,
			Haze = 1.2,
		},
		sky = { SunAngularSize = 11, StarCount = 0, CelestialBodiesShown = true },
		clouds = { Cover = 0.45, Density = 0.3, Color = C(255, 255, 255) },
		-- Saturation 0 (art-direction said 0.22): the grass alone reaches sat 0.46 (gap.py pass 4).
		colorCorrection = { Saturation = 0, Contrast = 0.12, Brightness = 0.02, TintColor = C(255, 251, 242) },
		bloom = { Intensity = 0.45, Size = 20, Threshold = 1.6 },
		sunRays = { Intensity = 0.04, Spread = 0.6 },
	},
}
