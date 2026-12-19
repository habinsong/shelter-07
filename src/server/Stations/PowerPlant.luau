--!strict
-- 전기원 스테이션: 기계실 디젤 발전기, 해치의 태양광 패널 2기와 풍력 터빈 1기.
-- 계산은 Needs/Energy가 하고, 여기서는 월드 모델과 프롬프트, 연출만 맡는다.
-- 세우기 전 설비는 반투명 윤곽(청사진)으로 서 있다.
local CollectionService = game:GetService("CollectionService")
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local Energy = require(script.Parent.Parent.Needs.Energy)
local ShelterNeeds = require(script.Parent.Parent.Needs.ShelterNeeds)
local State = require(script.Parent.Parent.Needs.State)
local Build = require(script.Parent.Parent.World.Build)
local Models = require(script.Parent.Parent.World.Models)
local Layout = require(script.Parent.Parent.World.Layout)
local SoundLoops = require(script.Parent.Parent.World.SoundLoops)
local StationBase = require(script.Parent.StationBase)
local P = Ctx.Palette
local C = Ctx.Balance.Climate

local PowerPlant = {}

local FACE_SOUTH = CFrame.Angles(0, math.pi, 0) -- 북쪽 벽에 등을 대고 방 안(+Z)을 본다
local GHOST = 0.62
local TURBINE_SPIN = 2.2 -- 바람 1.0일 때 rad/s. 실제 회전은 클라이언트 Senses/Spinner가 적분한다.

type Site = { model: Model, built: boolean }

local dieselSwitch: MeshPart
local dieselSmoke: ParticleEmitter
local dieselPrompt: ProximityPrompt
local solar: { Site } = {}
local turbine: Site
local rotor: MeshPart
local nacelle: MeshPart

local function setGhost(model: Model, ghost: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = if ghost then GHOST else 0
		end
	end
end

local function canPay(): boolean
	return ShelterNeeds.get("Power") >= C.Build.powerCost
end

local function diesel(parent: Model, hit: Instance)
	local origin = Layout.at("Machine", 6.5, 0, -8.5) * FACE_SOUTH
	local m = Models.spawn(parent, "DieselGen", origin)
	Models.hitbox(hit, "DieselHit", Vector3.new(5.4, 4.6, 3.4), origin * CFrame.new(0, 2.3, -0.28))
	dieselSwitch = Models.mesh(m, "Diesel_Switch")
	local exhaust = Models.mesh(m, "Diesel_Exhaust")
	dieselSmoke = Instance.new("ParticleEmitter")
	dieselSmoke.Rate = 0
	dieselSmoke.Lifetime = NumberRange.new(2, 3)
	dieselSmoke.Speed = NumberRange.new(2, 3)
	dieselSmoke.EmissionDirection = Enum.NormalId.Top
	dieselSmoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 2.2) })
	dieselSmoke.Transparency =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	dieselSmoke.Color = ColorSequence.new(Color3.fromHex("3E4448"))
	dieselSmoke.Parent = exhaust
	dieselPrompt = StationBase.attach(dieselSwitch, {
		action = "디젤 켜기",
		hold = 0.6,
		-- 켜져 있으면 언제든 끌 수 있다. 켜려면 침수가 없고 전기가 가득 차지 않아야 한다.
		enabled = function()
			return Energy.diesel() or (not Energy.flooded() and ShelterNeeds.get("Power") < C.Diesel.autoOff)
		end,
		onTrigger = function()
			Energy.setDiesel(not Energy.diesel())
			Cues.all("Click", dieselSwitch.Position)
		end,
	})
end

local function solarSite(parent: Model, hit: Instance, index: number, x: number, z: number)
	local origin = Layout.at("Hatch", x, 0, z)
	local m = Models.spawn(parent, "SolarPanel", origin, { name = "SolarPanel" .. index })
	Models.hitbox(hit, "SolarHit" .. index, Vector3.new(4.4, 2.8, 3.0), origin * CFrame.new(0, 1.4, 0))
	setGhost(m, true)
	local site: Site = { model = m, built = false }
	StationBase.attach(Models.mesh(m, "Solar_Stand"), {
		action = "패널 세우기",
		object = ("전력 %d"):format(C.Build.powerCost),
		hold = C.Build.hold,
		enabled = function()
			return not site.built and canPay()
		end,
		onTrigger = function()
			if site.built or not canPay() or not Energy.buildSolar() then
				return
			end
			ShelterNeeds.add("Power", -C.Build.powerCost)
			site.built = true
			setGhost(m, false)
			Cues.all("Patch", origin.Position)
		end,
	})
	table.insert(solar, site)
end

local function turbineSite(parent: Model, hit: Instance)
	local origin = Layout.at("Hatch", 6.5, 0, -1)
	local m = Models.spawn(parent, "Turbine", origin)
	Models.hitbox(hit, "TurbineBaseHit", Vector3.new(2.4, 0.7, 2.4), origin * CFrame.new(0, 0.35, 0))
	Models.hitbox(hit, "TurbineTowerHit", Vector3.new(1.0, 6.2, 1.0), origin * CFrame.new(0, 3.6, 0))
	setGhost(m, true)
	rotor = Models.mesh(m, "Turbine_Rotor")
	nacelle = Models.mesh(m, "Turbine_Nacelle")
	local site: Site = { model = m, built = false }
	turbine = site
	StationBase.attach(Models.mesh(m, "Turbine_Tower"), {
		action = "터빈 세우기",
		object = ("전력 %d"):format(C.Build.powerCost),
		hold = C.Build.hold,
		enabled = function()
			return not site.built and canPay()
		end,
		onTrigger = function()
			if site.built or not canPay() or not Energy.buildTurbine() then
				return
			end
			ShelterNeeds.add("Power", -C.Build.powerCost)
			site.built = true
			setGhost(m, false)
			SoundLoops.add(nacelle, "TurbineLoop")
			rotor:SetAttribute("SpinRate", 0)
			CollectionService:AddTag(rotor, "Spinner")
			Cues.all("Patch", origin.Position)
		end,
	})
	StationBase.attach(nacelle, {
		action = "터빈 멈추기",
		hold = 1,
		enabled = function()
			return site.built and State.get("Storm") == true and State.get("TurbineBraked") ~= true
		end,
		onTrigger = function()
			Energy.brake()
			Cues.all("Click", origin.Position)
		end,
	})
	StationBase.attach(Models.mesh(m, "Turbine_Base"), {
		action = "터빈 고치기",
		hold = 3,
		enabled = function()
			return site.built and Energy.turbineBroken()
		end,
		onTrigger = function()
			Energy.repair()
			Cues.all("Patch", origin.Position)
		end,
	})
end

function PowerPlant.build(parent: Model)
	local m = Build.model(parent, "PowerPlant")
	local hit = parent:FindFirstChild("Collision") :: Model
	diesel(m, hit)
	solarSite(m, hit, 1, -6.5, 3.5)
	solarSite(m, hit, 2, -6.5, -1.5)
	turbineSite(m, hit)
end

-- 새 판이 시작될 때 설비를 모두 청사진으로 되돌린다.
function PowerPlant.reset()
	if not turbine then
		return
	end
	for _, s in solar do
		s.built = false
		setGhost(s.model, true)
	end
	turbine.built = false
	setGhost(turbine.model, true)
	SoundLoops.remove(nacelle)
	CollectionService:RemoveTag(rotor, "Spinner")
end

-- 4Hz 표시 갱신: 디젤 연기·소리·스위치 색·프롬프트 글자, 터빈 회전 속도.
function PowerPlant.update()
	if not dieselSwitch then
		return
	end
	local on = Energy.diesel()
	dieselSmoke.Rate = if on then 14 else 0
	dieselPrompt.ActionText = if on then "디젤 끄기" else "디젤 켜기"
	dieselSwitch.Color = if on then P.Warn else P.Safe
	if on then
		SoundLoops.add(dieselSwitch, "DieselLoop")
	else
		SoundLoops.remove(dieselSwitch)
	end
	if turbine.built then
		local stormy = State.get("Storm") == true
		local still = Energy.turbineBroken() or (stormy and State.get("TurbineBraked") == true)
		local gust = if stormy then 2.5 else 1
		rotor:SetAttribute("SpinRate", if still then 0 else (State.get("Wind") or 0.65) * TURBINE_SPIN * gust)
		if still then
			SoundLoops.remove(nacelle)
		else
			SoundLoops.add(nacelle, "TurbineLoop")
		end
	end
end

return PowerPlant
