--!strict
-- 은신처 공유 수치 5종. 감소/회복/위기 판정만 담당한다.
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
local crisisFor: { [string]: number } = {}

function ShelterNeeds.names()
	return NEEDS
end

function ShelterNeeds.get(name: string): number
	return State.get(name) or 0
end

function ShelterNeeds.add(name: string, amount: number)
	State.set(name, math.clamp(ShelterNeeds.get(name) + amount, 0, 100))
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
	for n, v in Balance.Start do
		State.set(n, v)
	end
	extraDrain = {}
	crisisFor = {}
	State.set("Crisis", "")
end

function ShelterNeeds.dailyFood(playerCount: number)
	ShelterNeeds.add("Food", -Balance.FoodPerPlayerPerDay * playerCount * difficulty().food)
end

-- dt 초만큼 진행. 위기 중인 수치 이름 목록을 돌려준다.
function ShelterNeeds.step(dt: number, playerCount: number): { string }
	local crisis = {}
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
		ShelterNeeds.add(n, -drain * dt)
		if ShelterNeeds.get(n) <= 0 then
			crisisFor[n] = (crisisFor[n] or 0) + dt
			table.insert(crisis, n)
			if crisisFor[n] - dt <= 0 then
				ShelterNeeds.Crisis:Fire(n)
			end
		else
			crisisFor[n] = nil
		end
	end
	State.set("Crisis", table.concat(crisis, ","))
	return crisis
end

return ShelterNeeds
