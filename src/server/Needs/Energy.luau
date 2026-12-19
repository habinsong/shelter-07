--!strict
-- 전기원 계산. 월드와 스테이션은 모르고 수치와 상태만 다룬다.
-- 디젤은 전력을 빨리 주지만 탄소가 쌓인다. 탄소는 내려가지 않고 다음 날부터 이벤트를 세게 만든다.
local Ctx = require(script.Parent.Parent.Core.Context)
local State = require(script.Parent.State)
local ShelterNeeds = require(script.Parent.ShelterNeeds)
local PlayerNeeds = require(script.Parent.PlayerNeeds)
local Balance = Ctx.Balance
local C = Balance.Climate

local Energy = {}

-- 위상별 햇빛 세기
local SUN: { [string]: number } = { Dawn = 0.4, Day = 1, Dusk = 0.4 }

local diesel, flooded, storm, braked = false, false, false, false
local solarBuilt, turbineBuilt, turbineBroken = 0, false, false
local cleanPower, dirtyPower = 0, 0
local dieselToday = false
-- 지금 전기원별 초당 발전량(AR 렌즈와 홀로 테이블 표시용)
local output = { Diesel = 0, Solar = 0, Turbine = 0 }

local function publishTransition()
	local built = solarBuilt + (if turbineBuilt then 1 else 0)
	local total = cleanPower + dirtyPower
	local share = if total > 0 then cleanPower / total else 0
	State.set("CleanShare", math.floor(share * 100 + 0.5))
	State.set("Transition", math.min(100, built * C.buildPoints + share * C.cleanPoints))
end

function Energy.reset()
	diesel, flooded, storm, braked = false, false, false, false
	solarBuilt, turbineBuilt, turbineBroken = 0, false, false
	cleanPower, dirtyPower = 0, 0
	dieselToday = false
	output.Diesel, output.Solar, output.Turbine = 0, 0, 0
	State.set("Carbon", 0)
	State.set("Diesel", false)
	State.set("SolarBuilt", 0)
	State.set("TurbineBuilt", false)
	State.set("TurbineBroken", false)
	State.set("TurbineBraked", false)
	State.set("Storm", false)
	State.set("Wind", 0.65)
	State.set("DieselFreeDays", 0)
	publishTransition()
end

function Energy.wind(): number
	return 0.65 + 0.35 * math.sin(os.clock() / 17)
end

function Energy.sunlight(phase: string): number
	return (SUN[phase] or 0) * (if storm then C.Solar.stormMult else 1)
end

function Energy.carbon(): number
	return State.get("Carbon") or 0
end

-- 선택 장면에서 디젤을 태운 만큼. 스위치로 켠 것과 똑같이 디젤 전력과 디젤을 쓴 날로 센다.
function Energy.burnDiesel(power: number, carbon: number)
	dirtyPower += power
	dieselToday = true
	State.set("Carbon", math.clamp(Energy.carbon() + carbon, 0, 100))
	publishTransition()
end

function Energy.output(name: string): number
	return (output :: any)[name] or 0
end

function Energy.diesel(): boolean
	return diesel
end

function Energy.flooded(): boolean
	return flooded
end

function Energy.setDiesel(on: boolean): boolean
	if on and (flooded or ShelterNeeds.get("Power") >= C.Diesel.autoOff) then
		return false
	end
	diesel = on
	State.set("Diesel", on)
	return true
end

-- 침수로 기계실이 잠기면 디젤이 꺼지고 켤 수 없다
function Energy.setFlooded(on: boolean)
	flooded = on
	if on then
		Energy.setDiesel(false)
	end
end

function Energy.solarBuilt(): number
	return solarBuilt
end

function Energy.turbineBuilt(): boolean
	return turbineBuilt
end

function Energy.buildSolar(): boolean
	if solarBuilt >= C.Solar.units then
		return false
	end
	solarBuilt += 1
	State.set("SolarBuilt", solarBuilt)
	publishTransition()
	return true
end

function Energy.buildTurbine(): boolean
	if turbineBuilt then
		return false
	end
	turbineBuilt = true
	State.set("TurbineBuilt", true)
	publishTransition()
	return true
end

function Energy.setStorm(on: boolean)
	storm = on
	State.set("Storm", on)
	if on then
		-- 같은 날 두 번째 폭풍이면 제동 표시가 남아 있어 다시 멈출 수 없었다.
		braked = false
		State.set("TurbineBraked", false)
	elseif turbineBuilt and not braked then
		turbineBroken = true
		State.set("TurbineBroken", true)
	end
end

function Energy.brake()
	braked = true
	State.set("TurbineBraked", true)
end

function Energy.repair()
	turbineBroken = false
	State.set("TurbineBroken", false)
end

function Energy.turbineBroken(): boolean
	return turbineBroken
end

-- 사람이 돌린 수동 발전도 탄소 없는 전기로 센다.
function Energy.addCrank(amount: number)
	cleanPower += amount
	publishTransition()
end

-- 이벤트 강도 배율(1.0 ~ 1 + pressure)
function Energy.pressure(): number
	return 1 + C.pressure * Energy.carbon() / 100
end

function Energy.dayEnded()
	if not dieselToday then
		State.set("DieselFreeDays", (State.get("DieselFreeDays") or 0) + 1)
	end
	dieselToday = false
	State.set("TurbineBraked", false)
end

-- 이번 틱의 발전량. 소비와 합산한 잔량만 ShelterNeeds가 기록한다.
function Energy.step(dt: number, phase: string, totalDays: number): number
	output.Diesel, output.Solar, output.Turbine = 0, 0, 0
	if diesel then
		if flooded or ShelterNeeds.get("Power") >= C.Diesel.autoOff then
			Energy.setDiesel(false)
		else
			output.Diesel = C.Diesel.power
			dirtyPower += output.Diesel * dt
			dieselToday = true
			local mult = if totalDays <= Balance.ShortDays then C.shortRunCarbonMult else 1
			State.set("Carbon", math.min(100, Energy.carbon() + C.Diesel.carbon * mult * dt))
			for _, p in PlayerNeeds.participants() do
				PlayerNeeds.addCalm(p, -C.Diesel.calmDrain * dt)
			end
		end
	end
	if solarBuilt > 0 then
		output.Solar = C.Solar.power * solarBuilt * Energy.sunlight(phase)
	end
	local wind = Energy.wind()
	State.set("Wind", wind)
	if turbineBuilt and not turbineBroken and not (storm and braked) then
		output.Turbine = C.Turbine.power * wind
	end
	local clean = (output.Solar + output.Turbine) * dt
	cleanPower += clean
	publishTransition()
	return clean + output.Diesel * dt
end

return Energy
