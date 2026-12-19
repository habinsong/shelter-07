--!strict
-- 한 판의 시작, 진행, 종료, 로비 복귀를 담당한다.
local Players = game:GetService("Players")
local Ctx = require(script.Parent.Context)
local Cues = require(script.Parent.Cues)
local DayClock = require(script.Parent.DayClock)
local State = require(script.Parent.Parent.Needs.State)
local ShelterNeeds = require(script.Parent.Parent.Needs.ShelterNeeds)
local PlayerNeeds = require(script.Parent.Parent.Needs.PlayerNeeds)
local Energy = require(script.Parent.Parent.Needs.Energy)
local EventDirector = require(script.Parent.Parent.Events.EventDirector)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local Radio = require(script.Parent.Parent.Stations.Radio)
local PowerPlant = require(script.Parent.Parent.Stations.PowerPlant)
local Plant = require(script.Parent.Parent.Healing.Plant)
local MusicBox = require(script.Parent.Parent.Healing.MusicBox)
local RitualBase = require(script.Parent.Parent.Healing.RitualBase)
local Ar = require(script.Parent.Parent.Xr.ArService)
local Vr = require(script.Parent.Parent.Xr.VrService)
local Clock = require(script.Parent.Parent.World.Clock)
local LampRig = require(script.Parent.Parent.World.LampRig)
local StoryBoard = require(script.Parent.Parent.World.StoryBoard)
local MessTable = require(script.Parent.Parent.World.MessTable)
local Bulkhead = require(script.Parent.Parent.World.Bulkhead)
local Balance = Ctx.Balance

local RunController = {}
local phaseRemote = Ctx.Remotes.get("Phase")
local endingRemote = Ctx.Remotes.get("Ending")
local noticeRemote = Ctx.Remotes.get("Notice")
local totalDays = 0

function RunController.init()
	State.set("Phase", "Lobby")
	State.set("RunActive", false)
	State.set("Day", 0)
	State.set("ForecastOpen", false)
	State.set("Blackout", false)
	ShelterNeeds.reset()
	Energy.reset()

	Radio.Tuned:Connect(function(score: number)
		if State.get("RunActive") then
			EventDirector.reveal((State.get("Day") or 0) + 1, score)
		end
	end)

	DayClock.PhaseChanged:Connect(function(ph: string, day: number)
		if not State.get("RunActive") then
			return
		end
		State.set("Phase", ph)
		State.set("Day", day)
		phaseRemote:FireAllClients(ph, day, DayClock.length(), totalDays)
		if ph == "Dawn" then
			State.set("DayLen", DayClock.length())
			State.set("DayStartAt", workspace:GetServerTimeNow())
			ShelterNeeds.dailyFood(#PlayerNeeds.participants())
			MessTable.recordDay(day, ShelterNeeds.get("Food"))
			if not State.get("RunActive") then
				return
			end
			StoryBoard.set(day, totalDays)
			for _, side in Bulkhead.setDay(day) do
				noticeRemote:FireAllClients("Unlock" .. side)
			end
			Cues.all("Dawn", day)
		elseif ph == "Day" then
			EventDirector.scheduleDay(day)
		elseif ph == "Night" then
			Cues.all("Night")
		end
	end)

	DayClock.Tick:Connect(function(_, t: number, dt: number)
		if not State.get("RunActive") then
			return
		end
		local generatedPower = Energy.step(dt, State.get("Phase") or "Day", totalDays)
		if not State.get("RunActive") then
			return
		end
		ShelterNeeds.step(dt, #PlayerNeeds.participants(), generatedPower)
		if not State.get("RunActive") then
			return
		end
		PlayerNeeds.step(dt, LampRig.isDark())
		if State.get("RunActive") then
			Clock.update(t / DayClock.length())
		end
	end)

	DayClock.DayEnded:Connect(function()
		-- 날짜별 탄소를 쌓아 두었다가 엔딩 카드의 곡선으로 쓴다.
		local carbon = math.floor(Energy.carbon() + 0.5)
		local history = State.get("CarbonHistory") or ""
		State.set("CarbonHistory", if history == "" then tostring(carbon) else history .. "," .. carbon)
		Energy.dayEnded()
	end)

	ShelterNeeds.Crisis:Connect(function()
		RunController.finish("Silence")
	end)

	PlayerNeeds.Depleted:Connect(function(p: Player, key: string)
		if key == "Health" and p.Character then
			Cues.all("Collapse", p.Character:GetPivot().Position)
		end
		RunController.finish("Silence")
	end)

	Players.PlayerRemoving:Connect(function(p: Player)
		if State.get("RunActive") and p:GetAttribute("InRun") then
			p:SetAttribute("InRun", false)
			if #PlayerNeeds.participants() == 0 then
				DayClock.stop()
				EventDirector.stop()
				Ar.resetAll()
				ShelterNeeds.clearExtraDrains()
				Energy.setDiesel(false)
				State.set("RunActive", false)
				RunController.toLobby()
			end
		end
	end)
end

local function pickEnding(): string
	local c = Balance.Climate
	if Energy.carbon() >= c.lockedCarbon then
		return "Locked"
	elseif PlayerNeeds.averageCalm() >= 80 and (State.get("PlantStage") or 0) >= Balance.PlantStages then
		return "Garden"
	elseif (State.get("Transition") or 0) >= c.transitionNeed then
		return "Transition"
	elseif (State.get("DieselFreeDays") or 0) >= math.ceil(totalDays * c.frugalShare) then
		return "Frugal"
	end
	return "Endure"
end

function RunController.start(days: number, difficulty: string, list: { Player })
	if State.get("RunActive") or #list == 0 then
		return
	end
	totalDays = days
	State.set("Difficulty", difficulty)
	ShelterNeeds.reset()
	Ar.resetAll()
	for _, p in Players:GetPlayers() do
		p:SetAttribute("InRun", false)
	end
	for _, p in list do
		p:SetAttribute("InRun", true)
	end
	PlayerNeeds.resetAll()
	Plant.reset()
	MusicBox.reset()
	RitualBase.reset()
	StationBase.reset()
	Radio.close()
	State.set("RunActive", true)
	State.set("Day", 1)
	Energy.reset()
	PowerPlant.reset()
	EventDirector.reset()
	State.set("CarbonHistory", "")
	State.set("TotalDays", days)
	State.set("Blackout", false)
	State.set("Phase", "Dawn")
	DayClock.start(days, function()
		RunController.finish(pickEnding())
	end)
end

function RunController.finish(ending: string)
	if not State.get("RunActive") then
		return
	end
	State.set("RunActive", false)
	-- 결말 화면은 함께한 사람에게만 보낸다. 첫 화면에 있는 사람은 뺀다.
	local members = PlayerNeeds.participants()
	DayClock.stop()
	EventDirector.stop()
	Vr.ejectAll()
	Ar.resetAll()
	for _, p in Players:GetPlayers() do
		p:SetAttribute("InRun", false)
	end
	State.set("Phase", "Ended")
	State.set("Blackout", false)
	State.set("Heat", false)
	State.set("Breach", "")
	State.set("Storm", false)
	Radio.close()
	Energy.setDiesel(false)
	Bulkhead.raise("West")
	Bulkhead.raise("East")
	ShelterNeeds.clearExtraDrains()
	for _, p in members do
		endingRemote:FireClient(p, ending, State.get("Day") or 0)
	end
	task.delay(10, RunController.toLobby)
end

function RunController.toLobby()
	if State.get("RunActive") then
		return
	end
	State.set("Phase", "Lobby")
	StoryBoard.clear()
	for _, p in Players:GetPlayers() do
		p:SetAttribute("InRun", false)
		p:SetAttribute("Specialty", nil)
		PlayerNeeds.init(p)
		p:LoadCharacter()
	end
	phaseRemote:FireAllClients("Lobby", 0, DayClock.length(), 0)
end

return RunController
