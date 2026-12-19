--!strict
-- 채광정과 터빈 흡기 덕트는 벽체 안에서 끝난다. 옥외 월드나 전역 조명을 사용하지 않는다.
local Layout = require(script.Parent.Layout)
local Models = require(script.Parent.Models)
local Style = require(script.Parent.ModelStyle)
local Build = require(script.Parent.Build)
local Energy = require(script.Parent.Parent.Needs.Energy)
local State = require(script.Parent.Parent.Needs.State)

local HatchWorks = {}
local function at(x: number, y: number, z: number): CFrame
	return Layout.at("Hatch", x, y, z)
end

local function anchor(part: BasePart, cf: CFrame): Attachment
	local a = Instance.new("Attachment")
	a.CFrame = part.CFrame:ToObjectSpace(cf)
	a.Parent = part
	return a
end

local function window(kit: Model)
	local glass = Models.mesh(kit, "Roof_Glass")
	local sky = Models.mesh(kit, "Roof_Daylight")
	glass.CastShadow = false
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 80
	light.Range = 14
	light.Shadows = true
	light.Parent = glass
	local rays: { Beam } = {}
	for i = 0, 3 do
		local z = -5.44 + i * 3.125
		for j = 0, 2 do
			local x = -9.51 + j * 2.76
			local beam = Instance.new("Beam")
			beam.Attachment0 = anchor(glass, at(x, 10.44, z))
			beam.Attachment1 = anchor(glass, at(x + 1.25, 0.15, z - 1.45))
			beam.Width0, beam.Width1 = 2.42, 2.62
			beam.LightEmission = 0.7
			beam.LightInfluence = 0
			beam.Segments = 5
			beam.Parent = glass
			table.insert(rays, beam)
		end
	end
	local previous = -1
	local lastPhase = ""
	return function()
		local phase = State.get("Phase") or "Lobby"
		local sun = if phase == "Lobby" then 1 else Energy.sunlight(phase)
		if sun == previous and phase == lastPhase then
			return
		end
		previous, lastPhase = sun, phase
		local tint = if phase == "Dusk"
			then Color3.fromHex("FFC28B")
			elseif phase == "Dawn" then Color3.fromHex("B0D4FF")
			else Color3.fromHex("FFF5DE")
		sky.Material = if sun > 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		sky.Color = Color3.fromHex("142738"):Lerp(tint, math.sqrt(sun))
		light.Enabled = sun > 0
		light.Brightness = 2.35 * sun
		light.Color = tint
		for _, beam in rays do
			beam.Enabled = sun > 0
			beam.Color = ColorSequence.new(tint)
			beam.Transparency = NumberSequence.new(1 - 0.105 * sun, 1)
		end
	end
end

local function intake(kit: Model)
	local duct = Models.mesh(kit, "Duct_Iron")
	local streams: { ParticleEmitter } = {}
	for i = 0, 7 do
		local a = math.pi * i / 4
		local outlet = anchor(duct, at(6.9 + 2.14 * math.cos(a), 5.5 + 2.14 * math.sin(a), -5))
		local air = Instance.new("ParticleEmitter")
		air.Name = "IntakeFlow"
		air.Texture = "rbxasset://textures/particles/smoke_main.dds"
		air.Color = ColorSequence.new(Color3.fromHex("CEE5EF"))
		air.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.28, 0.58),
			NumberSequenceKeypoint.new(1, 1),
		})
		air.Size = NumberSequence.new(0.21, 0.58)
		air.Squash = NumberSequence.new(-1.8)
		air.LightInfluence = 0.48
		air.Orientation = Enum.ParticleOrientation.VelocityParallel
		air.EmissionDirection = Enum.NormalId.Back
		air.SpreadAngle = Vector2.new(6, 6)
		air.Parent = outlet
		table.insert(streams, air)
	end
	return function(wind: number)
		local speed = 3.8 + wind * 6.8
		for _, air in streams do
			air.Speed = NumberRange.new(speed * 0.85, speed)
			air.Rate = 1.8 + wind * 4
			air.Lifetime = NumberRange.new(6.5 / speed, 9.5 / speed)
		end
	end
end

local updateLight: () -> ()
local updateWind: (number) -> ()

function HatchWorks.build(parent: Model, hit: Instance): ({ Model }, Model)
	local kit = Models.spawn(parent, "HatchWorks", at(0, 0, 0))
	local datum = Models.mesh(kit, "Bay_Datum").CFrame
	local origin = at(0, 0.06, 0) * CFrame.Angles(0, math.pi, 0)
	local solar = { Build.model(parent, "SolarPanel1"), Build.model(parent, "SolarPanel2") }
	local turbine = Build.model(parent, "Turbine")
	for _, part in kit:GetDescendants() do
		if not part:IsA("MeshPart") then
			continue
		end
		part.CFrame = origin * datum:ToObjectSpace(part.CFrame)
		Style.applyBay(part)
		local index = part.Name:match("^PV(%d)_")
		if index then
			part.Parent = solar[tonumber(index) :: number]
		elseif part.Name:match("^Axial_") then
			part.Parent = turbine
		end
	end
	for i, z in { 2.16, -3.55 } do
		Models.hitbox(hit, "SolarHit" .. i, Vector3.new(6.83, 2, 4.32), at(-6.73, 1, z))
		Models.hitbox(
			hit,
			"SolarGlassHit" .. i,
			Vector3.new(6.7, 0.25, 4.45),
			at(-6.73, 2.45, z) * CFrame.Angles(math.rad(24), 0, 0)
		)
	end
	Models.hitbox(hit, "IntakeHit", Vector3.new(7.38, 9.12, 7.8), at(6.9, 4.56, -6.1))
	for i, x in { -11.32, 11.32 } do
		Models.hitbox(hit, "InverterHit" .. i, Vector3.new(1.42, 5.82, 4.15), at(x, 2.91, 5.54))
	end
	for i, x in { 5.52, 8.52 } do
		Models.hitbox(hit, "GuardHit" .. i, Vector3.new(0.44, 1.38, 0.44), at(x, 0.69, -1.64))
	end
	updateLight = window(kit)
	updateWind = intake(kit)
	HatchWorks.update()
	return solar, turbine
end

function HatchWorks.update()
	updateLight()
	updateWind((State.get("Wind") or 0.65) * (if State.get("Storm") then 2.5 else 1))
end

return HatchWorks
