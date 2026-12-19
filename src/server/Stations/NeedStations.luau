--!strict
-- 공기 필터, 정수기, 수동 발전기, 난로, 조리대. 각각 수치 하나를 올린다.
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local Energy = require(script.Parent.Parent.Needs.Energy)
local ShelterNeeds = require(script.Parent.Parent.Needs.ShelterNeeds)
local Specialty = require(script.Parent.Parent.Team.Specialty)
local Models = require(script.Parent.Parent.World.Models)
local Layout = require(script.Parent.Parent.World.Layout)
local StationBase = require(script.Parent.StationBase)
local Balance, P = Ctx.Balance, Ctx.Palette

local NeedStations = {}
local marks: { { part: Part, need: string } } = {}
local lastCrank: { [string]: number } = {}

local function boost(need: string, p: Player, spec: string?, pct: number?): number
	local cfg = Balance.Station[need]
	local mult = if spec then Specialty.bonus(p, spec, pct or 0.15) else 1
	return cfg.gain * mult
end

local Z_WEST = CFrame.Angles(0, -math.pi / 2, 0) -- 서쪽 벽: 정면이 +X(방 안쪽)
local Z_EAST = CFrame.Angles(0, math.pi / 2, 0) -- 동쪽 벽: 정면이 -X

local function filter(parent: Model, hit: Model)
	local m = Models.spawn(parent, "Filter", Layout.at("Machine", -11.9, 0, -5) * Z_WEST, { name = "AirFilter" })
	Models.hitbox(hit, "AirFilterHit", Vector3.new(2.2, 6, 4.2), Layout.at("Machine", -11.9, 3, -5))
	local body = Models.mesh(m, "Filter_Body")
	StationBase.attach(body, {
		action = "환기",
		hold = Balance.Station.Air.hold,
		cooldown = Balance.Station.Air.cooldown,
		onTrigger = function(p)
			ShelterNeeds.add("Air", boost("Air", p, "Fix"))
			Cues.all("Lever", body.Position)
		end,
	})
	table.insert(marks, { part = body, need = "Air" })
end

local function pump(parent: Model, hit: Model)
	local m = Models.spawn(parent, "Pump", Layout.at("Water", -10.2, 0, 0) * Z_WEST, { name = "WaterPump" })
	Models.hitbox(hit, "WaterPumpHit", Vector3.new(3.4, 5, 5), Layout.at("Water", -10.3, 2.5, 0))
	local body = Models.mesh(m, "Pump_Tank")
	StationBase.attach(body, {
		action = "펌프",
		hold = Balance.Station.Water.hold,
		cooldown = Balance.Station.Water.cooldown,
		onTrigger = function(p)
			ShelterNeeds.add("Water", boost("Water", p, "Fix", 0.1))
			Cues.all("Pump", body.Position)
		end,
	})
	table.insert(marks, { part = body, need = "Water" })
end

local function crank(parent: Model, hit: Model)
	local origin = Layout.at("Machine", -11.5, 0, 4) * CFrame.Angles(0, math.pi, 0)
	local m = Models.spawn(parent, "Generator", origin)
	Models.hitbox(hit, "GeneratorHit", Vector3.new(4.2, 4.6, 6), Layout.at("Machine", -11.2, 2.3, 4))
	local base = Models.mesh(m, "Gen_Base")
	local cfg = Balance.Station.Power
	-- 수동 발전기는 둘이 서야 한다. 플라이휠 양옆에 보이지 않는 손잡이 지점을 둔다.
	for _, side in { { "A", -1.3 }, { "B", 1.3 } } do
		local handle =
			Models.hitbox(m, "Handle" .. side[1], Vector3.new(1, 1, 1), origin * CFrame.new(-2.2, 3.2, side[2]))
		StationBase.attach(handle, {
			action = "수동 발전",
			hold = cfg.hold,
			cooldown = cfg.cooldown,
			onTrigger = function(p)
				local now = os.clock()
				local other = if side[1] == "A" then "B" else "A"
				local coop = lastCrank[other] and now - lastCrank[other] < cfg.coopWindow
				lastCrank[side[1]] = now
				local gain = cfg.gain * Specialty.bonus(p, "Fix", 0.15) * (if coop then cfg.coopMult else 1)
				ShelterNeeds.add("Power", gain)
				Energy.addCrank(gain)
				Cues.all("Crank", base.Position, coop)
			end,
		})
	end
	table.insert(marks, { part = base, need = "Power" })
end

local function stove(parent: Model, hit: Model)
	local m = Models.spawn(parent, "Stove", Layout.at("Kitchen", 8.6, 0, -6) * Z_EAST)
	Models.hitbox(hit, "StoveHit", Vector3.new(2.6, 3.4, 3.4), Layout.at("Kitchen", 8.7, 1.7, -6))
	local body = Models.mesh(m, "Stove_Body")
	local fire = Models.mesh(m, "Stove_Fire")
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("FF8A3C")
	light.Range = 12
	light.Brightness = 1.2
	light.Parent = fire
	local em = Instance.new("ParticleEmitter")
	em.Rate = 10
	em.Lifetime = NumberRange.new(0.6, 1)
	em.Speed = NumberRange.new(2, 3)
	em.EmissionDirection = Enum.NormalId.Top
	em.Size = NumberSequence.new(0.5, 0)
	em.Color = ColorSequence.new(Color3.fromHex("FF8A3C"), P.Warn)
	em.LightEmission = 0.4
	em.Parent = fire
	fire:SetAttribute("Warmth", true)
	StationBase.attach(body, {
		action = "불 피우기",
		hold = Balance.Station.Warmth.hold,
		cooldown = Balance.Station.Warmth.cooldown,
		onTrigger = function(p)
			ShelterNeeds.add("Warmth", boost("Warmth", p, nil))
			Cues.all("Fire", body.Position)
		end,
	})
	table.insert(marks, { part = body, need = "Warmth" })
	NeedStations._fire = { light = light, em = em }
end

local function kitchen(parent: Model, hit: Model)
	local m = Models.spawn(parent, "KitchenCounter", Layout.at("Kitchen", 8.4, 0, 4) * Z_EAST, { name = "Kitchen" })
	Models.hitbox(hit, "KitchenHit", Vector3.new(3, 3, 6.1), Layout.at("Kitchen", 8.45, 1.5, 4))
	local pot = Models.spawn(m, "CookPot", Layout.at("Kitchen", 8.4, 3.0, 4) * Z_EAST)
	local body = Models.mesh(m, "KitchenCounter_Body")
	local steam = Instance.new("ParticleEmitter")
	steam.Rate = 0
	steam.Lifetime = NumberRange.new(1, 1.8)
	steam.Speed = NumberRange.new(1.5, 2.5)
	steam.EmissionDirection = Enum.NormalId.Top
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.8) })
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	steam.Color = ColorSequence.new(P.Fluorescent)
	steam.Parent = Models.mesh(pot, "CookPot_Body")
	steam:SetAttribute("Name", "Steam")
	StationBase.attach(body, {
		action = "요리",
		hold = Balance.Station.Food.hold,
		cooldown = Balance.Station.Food.cooldown,
		onTrigger = function(p)
			ShelterNeeds.add("Food", boost("Food", p, "Cook"))
			steam:Emit(18)
			Cues.all("Sizzle", body.Position)
		end,
	})
	table.insert(marks, { part = body, need = "Food" })
end

function NeedStations.build(parent: Model)
	local hit = parent:FindFirstChild("Collision") :: Model
	filter(parent, hit)
	pump(parent, hit)
	crank(parent, hit)
	stove(parent, hit)
	kitchen(parent, hit)
end

function NeedStations.update()
	for _, m in marks do
		StationBase.arMark(m.part, m.need)
	end
	local f = NeedStations._fire
	if f then
		local warm: number = require(script.Parent.Parent.Needs.State).get("Warmth") or 0
		f.em.Rate = if warm > 15 then 8 + warm / 8 else 0
		f.light.Brightness = if warm > 15 then 1.2 else 0
	end
end

return NeedStations
