--!strict
-- 게임 속 VR 가상 세계 3종(숲, 바다, 별밤). 방 밖 별도 구역에 만든다.
local Build = require(script.Parent.Parent.World.Build)
local Models = require(script.Parent.Parent.World.Models)

local VrWorld = {}
VrWorld.names = { "Forest", "Sea", "Night" }

local ORIGINS = {
	Forest = Vector3.new(400, 200, 400),
	Sea = Vector3.new(400, 600, 400),
	Night = Vector3.new(400, 1000, 400),
}

-- 위쪽에서 아래로 쏘아 지면 높이를 찾는다.
local function ground(at: Vector3): Vector3
	local hit = workspace:Raycast(at + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0))
	return if hit then hit.Position else at
end

local TREES = { "TreePine", "TreeBroad", "TreeBirch" }

-- 숲: 지형·나무·바위·통나무·고사리·풀은 모두 Blender 모델이다.
local function forest(m: Model, o: Vector3, rng: Random)
	Models.spawn(m, "ForestTerrain", CFrame.new(o + Vector3.new(0, -0.5, 0)))
	local function scatter(name: string, count: number, minR: number, scale: NumberRange)
		for _ = 1, count do
			local x, z = rng:NextNumber(-85, 85), rng:NextNumber(-85, 85)
			if math.sqrt(x * x + z * z) > minR then
				local inst = Models.spawn(
					m,
					name,
					CFrame.new(o + Vector3.new(x, 1, z)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
				)
				inst:ScaleTo(rng:NextNumber(scale.Min, scale.Max))
			end
		end
	end
	for _, t in TREES do
		scatter(t, 9, 10, NumberRange.new(0.8, 1.3))
	end
	scatter("RockA", 5, 8, NumberRange.new(0.7, 1.2))
	scatter("RockB", 4, 8, NumberRange.new(0.7, 1.2))
	scatter("RockC", 3, 8, NumberRange.new(0.7, 1.2))
	scatter("Log", 4, 8, NumberRange.new(0.8, 1.2))
	scatter("Fern", 25, 4, NumberRange.new(0.8, 1.4))
	scatter("GrassTuft", 40, 3, NumberRange.new(0.8, 1.4))
end

function VrWorld.build()
	local m = Build.model(workspace, "VrWorlds")
	local rng = Random.new(60)

	forest(m, ORIGINS.Forest, rng)

	local s = ORIGINS.Sea
	-- 모델은 모래가 +X라서 한 바퀴 돌려 모래를 -X, 바다를 +X로 둔다.
	local turn = CFrame.Angles(0, math.pi, 0)
	Models.spawn(m, "SeaShore", CFrame.new(s) * turn)
	Models.spawn(m, "SeaWater", CFrame.new(s) * turn)
	for _, name in { "RockA", "RockB", "RockC", "Log" } do
		for _ = 1, 4 do
			local x, z = rng:NextNumber(-62, -36), rng:NextNumber(-60, 60)
			local at = ground(s + Vector3.new(x, 0, z))
			local inst = Models.spawn(m, name, CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
			inst:ScaleTo(rng:NextNumber(0.7, 1.2))
		end
	end

	local n = ORIGINS.Night
	Models.spawn(m, "NightTerrain", CFrame.new(n))
	Models.spawn(m, "NightStars", CFrame.new(n))
	local moonAt = n + Vector3.new(60, 80, -70)
	Models.spawn(m, "NightMoon", CFrame.new(moonAt))
	-- 달 표면 분화구가 보이도록 시청자 쪽 비스듬히 빛을 둔다.
	local lamp = Instance.new("Part")
	lamp.Name = "MoonLight"
	lamp.Anchored = true
	lamp.CanCollide = false
	lamp.CanQuery = false
	lamp.Transparency = 1
	lamp.Size = Vector3.one
	lamp.Position = moonAt + Vector3.new(-14, -12, 18)
	lamp.Parent = m
	local light = Instance.new("PointLight")
	light.Range = 40
	light.Brightness = 3
	light.Color = Color3.fromHex("DCE6EE")
	light.Parent = lamp
	return m
end

function VrWorld.spot(world: string): CFrame
	local o = ORIGINS[world]
	if world == "Sea" then
		-- 모래사장에 서서 바다를 본다
		return CFrame.lookAt(o + Vector3.new(-50, 4.2, 0), o + Vector3.new(30, -1, 14))
	end
	if world == "Night" then
		-- 달이 시야 위쪽에 걸리게 본다
		return CFrame.lookAt(o + Vector3.new(0, 6, 0), o + Vector3.new(40, 40, -45))
	end
	return CFrame.lookAt(o + Vector3.new(0, 6, 0), o + Vector3.new(30, 8, 20))
end

return VrWorld
