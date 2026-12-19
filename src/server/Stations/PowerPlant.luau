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
local HatchWorks = require(script.Parent.Parent.World.HatchWorks)
local Layout = require(script.Parent.Parent.World.Layout)
local SoundLoops = require(script.Parent.Parent.World.SoundLoops)
local StationBase = require(script.Parent.StationBase)
local P = Ctx.Palette
local C = Ctx.Balance.Climate

local PowerPlant = {}

local FACE_SOUTH = CFrame.Angles(0, math.pi, 0) -- 북쪽 벽에 등을 대고 방 안(+Z)을 본다
local GHOST = 0.46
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
			local preview = d.Name == "Axial_Rotor" or d.Name:match("^PV%d_") and not d.Name:match("_Stand$")
			d.Transparency = if ghost and preview then GHOST else 0
		end
	end
end

-- AR 렌즈로 볼 때 설비 위에 지금 발전량을 띄운다. 디젤은 탄소가 나오므로 색을 달리한다.
local function arOutput(part: BasePart, perSec: number, clean: boolean)
	if perSec > 0 and State.get("RunActive") then
		part:SetAttribute("ArKind", "Power")
		part:SetAttribute("ArClean", clean)
		part:SetAttribute("ArText", ("전력 +%.2f/초"):format(perSec))
		CollectionService:AddTag(part, "ArTag")
	else
		CollectionService:RemoveTag(part, "ArTag")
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

local function solarSite(m: Model, index: number)
	local stand = Models.mesh(m, "PV" .. index .. "_Stand")
	setGhost(m, true)
	local site: Site = { model = m, built = false }
	StationBase.attach(stand, {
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
			Cues.all("Patch", stand.Position)
		end,
	})
	table.insert(solar, site)
end

local function turbineSite(m: Model)
	local button = Models.mesh(m, "Axial_Red")
	setGhost(m, true)
	rotor = Models.mesh(m, "Axial_Rotor")
	nacelle = Models.mesh(m, "Axial_Nacelle")
	local site: Site = { model = m, built = false }
	turbine = site
	StationBase.attach(button, {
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
			Cues.all("Patch", button.Position)
		end,
	})
	StationBase.attach(button, {
		action = "터빈 멈추기",
		hold = 1,
		enabled = function()
			return site.built and State.get("Storm") == true and State.get("TurbineBraked") ~= true
		end,
		onTrigger = function()
			Energy.brake()
			Cues.all("Brake", nacelle.Position)
		end,
	})
	StationBase.attach(button, {
		action = "터빈 고치기",
		hold = 3,
		enabled = function()
			return site.built and Energy.turbineBroken()
		end,
		onTrigger = function()
			Energy.repair()
			Cues.all("Patch", button.Position)
		end,
	})
end

function PowerPlant.build(parent: Model)
	local m = Build.model(parent, "PowerPlant")
	local hit = parent:FindFirstChild("Collision") :: Model
	diesel(m, hit)
	local panels, fan = HatchWorks.build(m, hit)
	solar = {}
	for index, panel in panels do
		solarSite(panel, index)
	end
	turbineSite(fan)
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
	HatchWorks.update()
	if on ~= dieselSwitch:HasTag("SoundLoop") and State.get("RunActive") then
		Cues.all(if on then "Ignition" else "CoastDown", dieselSwitch.Position)
	end
	dieselSmoke.Rate = if on then 14 else 0
	dieselPrompt.ActionText = if on then "디젤 끄기" else "디젤 켜기"
	dieselSwitch.Color = if on then P.Warn else P.Safe
	arOutput(dieselSwitch, Energy.output("Diesel"), false)
	arOutput(nacelle, Energy.output("Turbine"), true)
	for i, s in solar do
		local share = if s.built then Energy.output("Solar") / Energy.solarBuilt() else 0
		arOutput(Models.mesh(s.model, "PV" .. i .. "_Stand"), share, true)
	end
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
			if Energy.turbineBroken() and nacelle:HasTag("SoundLoop") and State.get("RunActive") then
				Cues.all("Fracture", nacelle.Position)
			end
			SoundLoops.remove(nacelle)
		else
			SoundLoops.add(nacelle, "TurbineLoop")
		end
	end
end

return PowerPlant
