--!strict
-- 은신처 공유 수치 5종. 감소/회복/고갈 판정만 담당한다.
local Ctx = require(script.Parent.Parent.Core.Context)
local State = require(script.Parent.State)
local Balance = Ctx.Balance

local NEEDS = { "Air", "Water", "Power", "Warmth", "Food" }

local function difficulty()
	return Balance.Difficulty[State.get("Difficulty") or "Normal"] or Balance.Difficulty.Normal
end

local ShelterNeeds = {}
ShelterNeeds.Crisis = Ctx.Signal.new() -- (needName)
local extraDrain: { [string]: { [string]: number } } = {}

function ShelterNeeds.names()
	return NEEDS
end

function ShelterNeeds.get(name: string): number
	return State.get(name) or 0
end

function ShelterNeeds.add(name: string, amount: number)
	local value = math.clamp(ShelterNeeds.get(name) + amount, 0, 100)
	State.set(name, value)
	if value == 0 and State.get("RunActive") and table.find(NEEDS, name) then
		ShelterNeeds.Crisis:Fire(name)
	end
end

function ShelterNeeds.setExtraDrain(name: string, perSec: number, source: string?)
	local src = source or "default"
	local map = extraDrain[name]
	if perSec == 0 then
		if map then
			map[src] = nil
			if next(map) == nil then
				extraDrain[name] = nil
			end
		end
	else
		if not map then
			map = {}
			extraDrain[name] = map
		end
		map[src] = perSec
	end
end

function ShelterNeeds.clearExtraDrains()
	extraDrain = {}
end

function ShelterNeeds.lowest(): (string, number)
	local bestName, bestVal = NEEDS[1], 101
	for _, n in NEEDS do
		local v = ShelterNeeds.get(n)
		if v < bestVal then
			bestName, bestVal = n, v
		end
	end
	return bestName, bestVal
end

function ShelterNeeds.reset()
	State.set("AidReceived", false)
	for n, v in Balance.Start do
		State.set(n, v)
	end
	extraDrain = {}
end

-- 통신 지원은 판당 한 번, 가득 차지 않은 공유 자원 두 종류에만 지급한다.
local function eligible(): { string }
	local choices = {}
	for _, name in NEEDS do
		if ShelterNeeds.get(name) < 100 then
			table.insert(choices, name)
		end
	end
	return choices
end

function ShelterNeeds.canRequestAid(): boolean
	return State.get("RunActive") == true and not State.get("AidReceived") and #eligible() >= 2
end

function ShelterNeeds.requestAid(): boolean
	if not ShelterNeeds.canRequestAid() then
		return false
	end
	State.set("AidReceived", true)
	local choices = eligible()
	for _ = 1, 2 do
		local name = table.remove(choices, math.random(#choices)) :: string
		ShelterNeeds.add(name, difficulty().aid)
	end
	return true
end

function ShelterNeeds.dailyFood(playerCount: number)
	ShelterNeeds.add("Food", -Balance.FoodPerPlayerPerDay * playerCount * difficulty().food)
end

-- 발전량과 소비량을 합산한 실제 잔량으로 고갈을 판정한다.
function ShelterNeeds.step(dt: number, playerCount: number, generatedPower: number)
	for _, n in NEEDS do
		local drain = ((Balance.DrainPerPlayer[n] or 0) * playerCount + (Balance.DrainFlat[n] or 0))
			* difficulty().drain
		local extra = 0
		if extraDrain[n] then
			for _, v in extraDrain[n] do
				extra += v
			end
		end
		drain += extra
		-- 0에서 먼저 소비를 차감하면 부족분이 사라지고, 발전 직전의 0으로 위기를 오판한다.
		local gain = if n == "Power" then generatedPower else 0
		ShelterNeeds.add(n, gain - drain * dt)
		if not State.get("RunActive") then
			return
		end
	end
end

return ShelterNeeds
