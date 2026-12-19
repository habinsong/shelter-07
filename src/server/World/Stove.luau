--!strict
local Build = require(script.Parent.Build)
local Models = require(script.Parent.Models)
local SoundLoops = require(script.Parent.SoundLoops)
local Stove = {}

local iron = Color3.fromHex("303338")
local trim = Color3.fromHex("505054")
local soot = Color3.fromHex("201C1A")
local brass = Color3.fromHex("AE8151")
local V, CF = Vector3.new, CFrame.new

local function flames(source: BasePart, name: string, size: number, life: number, color: string)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = "rbxasset://textures/particles/fire_main.dds"
	e.Lifetime = NumberRange.new(life * 0.63, life)
	e.Speed = NumberRange.new(1.15, 1.65)
	e.Acceleration = V(0, 0.9, 0)
	e.SpreadAngle = Vector2.new(10, 6)
	e.Rotation = NumberRange.new(-22, 22)
	e.RotSpeed = NumberRange.new(-45, 45)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.65),
		NumberSequenceKeypoint.new(0.32, size, size * 0.14),
		NumberSequenceKeypoint.new(1, 0.08),
	})
	e.Squash = NumberSequence.new(0.1, 0.85)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.65),
		NumberSequenceKeypoint.new(0.16, 0.08),
		NumberSequenceKeypoint.new(0.62, 0.32),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Color = ColorSequence.new(Color3.fromHex(color), Color3.fromHex("E53B0C"))
	e.LightEmission = 0.86
	e.LightInfluence = 0
	e.Parent = source
	return e
end

function Stove.build(model: Model, warmthAtStart: number): (number) -> ()
	local base = model:GetPivot()
	local function part(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		local p =
			Build.part(model, name, size, base * cf, color, material or Enum.Material.Metal, { CanCollide = false })
		p.CanQuery = false
		p.CanTouch = false
		return p
	end

	-- 원본 통짜 몸체는 프롬프트와 AR 기준으로 남기고 문 뒤에 실제 연소실을 만든다.
	local body = Models.mesh(model, "Stove_Body")
	body.Transparency = 1
	body.CastShadow = false
	part("Back", V(3.2, 2.83, 0.18), CF(0, 1.74, 1.11), iron)
	part("AshBox", V(3.2, 0.56, 2.4), CF(0, 0.6, 0), iron)
	part("Lintel", V(3.2, 0.62, 2.4), CF(0, 2.86, 0), iron)
	for _, s in { -1, 1 } do
		part("Side", V(0.44, 1.67, 2.4), CF(s * 1.38, 1.715, 0), iron)
		for _, z in { -0.92, 0.92 } do
			part("Foot", V(0.31, 0.34, 0.35), CF(s * 1.37, 0.17, z), iron)
		end
		part("Hinge", V(0.15, 0.32, 0.19), CF(1.43, 1.72 + 0.71 * s, -1.31), trim)
		part("Latch", V(0.24, 0.09, 0.14), CF(-1.46, 1.72 + 0.4 * s, -1.34), brass)
	end
	part("AshLip", V(3.25, 0.07, 0.44), CF(0, 0.57, -1.34), trim)
	for i = -3, 3 do
		part("AirSlot", V(0.14, 0.12, 0.025), CF(i * 0.23, 0.435, -1.205), soot)
	end
	for row = 0, 3 do
		for col = -1, 1 do
			part(
				"Firebrick",
				V(0.76, 0.4, 0.12),
				CF(col * 0.78, 1.09 + row * 0.42, 0.95),
				Color3.fromHex("654537"),
				Enum.Material.Concrete
			)
		end
	end
	for _, s in { -1, 1 } do
		local log = part(
			"CharredLog",
			V(1.94, 0.32, 0.32),
			CF(0, 1.08, s * 0.36 - 0.35) * CFrame.Angles(0, s * 0.23, s * 0.04),
			Color3.fromHex("34241E"),
			Enum.Material.Wood
		)
		log.Shape = Enum.PartType.Cylinder
	end
	local rng = Random.new(7)
	local coals: { Part } = {}
	for i = 1, 15 do
		local x = (i - 8) * 0.14
		local cf = CF(x, 0.95, rng:NextNumber(-1.06, -0.92)) * CFrame.Angles(0, i, rng:NextNumber(-0.4, 0.4))
		part("Charcoal", V(rng:NextNumber(0.13, 0.23), 0.13, 0.18), cf, soot, Enum.Material.Slate)
		local seam = CF(x, rng:NextNumber(0.935, 0.995), -1.14) * CFrame.Angles(0, 0, rng:NextNumber(-0.45, 0.45))
		table.insert(coals, part("Ember", V(rng:NextNumber(0.045, 0.14), 0.028, 0.044), seam, soot))
	end
	part("Grate", V(2.32, 0.06, 0.07), CF(0, 1.04, -1.19), iron)
	for i = -2, 2 do
		part("GrateTooth", V(0.045, 0.25, 0.07), CF(i * 0.45, 1, -1.19), iron)
	end

	-- 기존 불꽃 메시는 장작 사이의 좁은 입자 방출 영역으로만 사용한다.
	local source = Models.mesh(model, "Stove_Fire")
	source.Transparency = 1
	source.CastShadow = false
	source.CanQuery = false
	source.Size = V(1.59, 0.06, 0.28)
	source.CFrame = base * CF(0, 1.13, -0.47)
	source:SetAttribute("Warmth", true)
	local flame = flames(source, "Flame", 0.9, 0.73, "FF9C28")
	local core = flames(source, "Core", 0.56, 0.39, "FFF491")
	local sparks = flames(source, "Sparks", 0.07, 0.68, "FFCF65")
	sparks.Texture = "rbxasset://textures/particles/fire_sparks_main.dds"
	sparks.SpreadAngle = Vector2.new(24, 10)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("FF903D")
	light.Range = 9
	light.Parent = source

	local lit: boolean? = nil
	local function update(warmth: number)
		local burning = warmth > 15
		local heat = math.clamp(warmth / 100, 0, 1)
		if burning ~= lit then
			lit = burning
			if burning then
				SoundLoops.add(source, "Hearth")
			else
				SoundLoops.remove(source)
			end
			flame.Enabled, core.Enabled, sparks.Enabled = burning, burning, burning
			light.Enabled = burning
			for i, p in coals do
				p.Material = if burning then Enum.Material.Neon else Enum.Material.Slate
				p.Color = if burning then Color3.fromHex(if i % 3 == 0 then "E76314" else "992606") else soot
			end
		end
		if burning then
			flame.Rate = 14 + 28 * heat
			core.Rate = 19 + 24 * heat
			sparks.Rate = 3 + 8 * heat
			light.Brightness = (0.7 + heat * 1.55) * rng:NextNumber(0.88, 1.12)
		end
	end
	update(warmthAtStart)
	return update
end

return Stove
