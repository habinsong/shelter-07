--!strict
-- 하루 60초 시계. 위상 전환과 일차 종료를 알린다.
local Ctx = require(script.Parent.Context)
local Balance = Ctx.Balance

local DayClock = {}
DayClock.PhaseChanged = Ctx.Signal.new() -- (phase, day)
DayClock.DayEnded = Ctx.Signal.new() -- (day)
DayClock.Tick = Ctx.Signal.new() -- (day, t, dt)

local token = 0

-- 테스트용: workspace 속성 DayLength로 하루 길이를 줄일 수 있다.
local function scale(): number
	local len = workspace:GetAttribute("DayLength")
	return if typeof(len) == "number" and len > 5 then len / Balance.DayLength else 1
end

local function phaseAt(t: number, k: number): string
	if t < Balance.DawnEnd * k then
		return "Dawn"
	elseif t < Balance.DuskStart * k then
		return "Day"
	elseif t < Balance.NightStart * k then
		return "Dusk"
	end
	return "Night"
end

function DayClock.length(): number
	return Balance.DayLength * scale()
end

function DayClock.start(totalDays: number, onDone: () -> ())
	token += 1
	local mine = token
	task.spawn(function()
		for day = 1, totalDays do
			local k = scale()
			local len = Balance.DayLength * k
			local t, last = 0, ""
			local prev = os.clock()
			while t < len do
				if mine ~= token then
					return
				end
				task.wait(0.25)
				local now = os.clock()
				local dt = now - prev
				prev = now
				t += dt
				local ph = phaseAt(t, k)
				if ph ~= last then
					last = ph
					DayClock.PhaseChanged:Fire(ph, day)
				end
				DayClock.Tick:Fire(day, t, dt)
			end
			if mine ~= token then
				return
			end
			DayClock.DayEnded:Fire(day)
		end
		if mine == token then
			onDone()
		end
	end)
end

function DayClock.stop()
	token += 1
end

return DayClock
