--!strict
-- 일차 표에 따라 이벤트를 뽑아 일정에 건다.
local Ctx = require(script.Parent.Parent.Core.Context)
local DayClock = require(script.Parent.Parent.Core.DayClock)
local State = require(script.Parent.Parent.Needs.State)
local Days = require(Ctx.Shared.Config.Days)
local Balance = Ctx.Balance
local C = Balance.Climate

local CATALOG = {
	Heat = require(script.Parent.Catalog.Heat),
	Flood = require(script.Parent.Catalog.Flood),
	Blackout = require(script.Parent.Catalog.Blackout),
	Storm = require(script.Parent.Catalog.Storm),
	Forecast = require(script.Parent.Catalog.Forecast),
	Choice = require(script.Parent.Catalog.Choice),
	Breach = require(script.Parent.Catalog.Breach),
}

local EventDirector = {}
local token = 0
local active: { [string]: boolean } = {}
local plans: { [number]: { string } } = {}
-- 날씨로 오는 이벤트. 탄소가 쌓이면 이쪽이 늘어난다. 예보도 이것만 알려 준다.
local HAZARD = { Heat = true, Flood = true, Storm = true, Blackout = true, Breach = true }

function EventDirector.activeCount(): number
	local n = 0
	for _ in active do
		n += 1
	end
	return n
end

local function trigger(name: string, mine: number)
	if mine ~= token or active[name] or EventDirector.activeCount() >= 2 then
		return
	end
	active[name] = true
	Ctx.Remotes.get("Notice"):FireAllClients(name)
	task.spawn(function()
		local ok, err = pcall(CATALOG[name].run)
		if not ok then
			warn("[Event] " .. name .. ": " .. tostring(err))
		end
		active[name] = nil
	end)
end

-- 그날 이벤트 목록을 한 번 뽑아 둔다. 탄소가 높으면 날씨 이벤트가 늘어난다(최대 2건).
function EventDirector.plan(day: number): { string }
	local known = plans[day]
	if known then
		return known
	end
	local entry = Days[math.clamp(day, 1, #Days)]
	local list: { string } = {}
	for _ = 1, entry.count do
		table.insert(list, entry.pool[math.random(#entry.pool)])
	end
	if day >= 3 then
		local extra = math.min(2, math.floor((State.get("Carbon") or 0) / C.extraEventPerCarbon))
		local weather = {}
		for _, name in entry.pool do
			if HAZARD[name] then
				table.insert(weather, name)
			end
		end
		if #weather == 0 then
			weather = { "Heat", "Flood" }
		end
		for _ = 1, extra do
			table.insert(list, weather[math.random(#weather)])
		end
	end
	plans[day] = list
	return list
end

-- 내일 날씨 이벤트를 보여 준다. score 1이면 하나, 2이면 전부.
function EventDirector.reveal(day: number, score: number)
	local names: { string } = {}
	for _, name in EventDirector.plan(day) do
		if HAZARD[name] and not table.find(names, name) then
			table.insert(names, name)
		end
	end
	if score < 2 then
		names = { names[1] } :: { string }
	end
	Ctx.Remotes.get("Notice"):FireAllClients("Forecast:" .. table.concat(names, ","))
end

function EventDirector.scheduleDay(day: number)
	token += 1
	local mine = token
	local list = EventDirector.plan(day)
	local k = DayClock.length() / Balance.DayLength
	local lo, hi = Balance.EventWindow[1] * k, Balance.EventWindow[2] * k
	-- 라디오 예보는 매일 한 번 열린다.
	task.delay((20 - Balance.DawnEnd) * k, trigger, "Forecast", mine)
	for i, name in list do
		local at = lo + (hi - lo) * ((i - 1 + math.random()) / #list)
		task.delay(at - Balance.DawnEnd * k, trigger, name, mine)
	end
end

function EventDirector.reset()
	plans = {}
end

function EventDirector.stop()
	token += 1
end

function EventDirector.force(name: string)
	trigger(name, token)
end

return EventDirector
