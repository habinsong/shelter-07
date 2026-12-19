--!strict
-- 라디오: 예보 이벤트가 열려 있을 때만 주파수를 맞출 수 있다. 점수가 높을수록 내일을 더 많이 본다.
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local State = require(script.Parent.Parent.Needs.State)
local ShelterNeeds = require(script.Parent.Parent.Needs.ShelterNeeds)
local PlayerNeeds = require(script.Parent.Parent.Needs.PlayerNeeds)
local Build = require(script.Parent.Parent.World.Build)
local Models = require(script.Parent.Parent.World.Models)
local Chairs = require(script.Parent.Parent.World.Chairs)
local Layout = require(script.Parent.Parent.World.Layout)
local SoundLoops = require(script.Parent.Parent.World.SoundLoops)
local StationBase = require(script.Parent.StationBase)
local Balance, P = Ctx.Balance, Ctx.Palette

local Radio = {}
Radio.Tuned = Ctx.Signal.new() -- (score: 1 | 2)
local body: Part
local pending: { [Player]: number } = {}
local TUNE_TIMEOUT = 12 -- 이 안에 결과가 없으면 가장 낮은 점수로 처리

-- score: 0 빗나감, 1 좋음, 2 정확. 예보가 이미 닫혔으면 아무 일도 없다.
function Radio.finish(p: Player, score: number)
	if not pending[p] then
		return
	end
	pending[p] = nil
	if State.get("ForecastOpen") ~= true then
		return
	end
	Radio.close()
	if score >= 1 then
		Cues.all("Lock", body.Position)
		if p:GetAttribute("Specialty") == "Comms" then
			for _, q in PlayerNeeds.participants() do
				PlayerNeeds.addCalm(q, 8)
			end
		end
		Radio.Tuned:Fire(score)
	end
end

function Radio.build(parent: Model)
	-- 편집 모드 미리보기에서는 서버 이벤트를 쓸 수 없어 연결을 건너뛴다.
	if game:GetService("RunService"):IsRunning() then
		Ctx.Remotes.get("TuneResult").OnServerEvent:Connect(function(p: Player, score: unknown)
			-- 0.15초 미만 비정상 즉시 응답만 빗나감 처리(왼쪽 구간 정상 입력은 허용)
			local started = pending[p]
			if started and (score == 0 or score == 1 or score == 2) then
				Radio.finish(p, if os.clock() - started < 0.15 then 0 else score :: number)
			end
		end)
		game:GetService("Players").PlayerRemoving:Connect(function(p)
			pending[p] = nil
		end)
	end
	local east = CFrame.Angles(0, math.pi / 2, 0)
	local m = Build.model(parent, "Radio")
	Models.spawn(m, "RadioShelf", Layout.at("Comms", 10.55, 0, 0) * east)
	Models.hitbox(parent.Collision, "RadioShelfHit", Vector3.new(2.8, 2.4, 5.1), Layout.at("Comms", 10.55, 1.2, 0))
	-- 통신 데스크: 남쪽 벽에 붙이고 의자는 북쪽에서 책상을 본다.
	local desk = Models.spawn(m, "CommsDesk", Layout.at("Comms", -3, 0, 8.6))
	local mic = Models.mesh(desk, "CommsDesk_MicHead")
	StationBase.attach(mic, {
		action = "지원 요청",
		hold = 2,
		enabled = ShelterNeeds.canRequestAid,
		onTrigger = function()
			if ShelterNeeds.requestAid() then
				Cues.all("Lock", mic.Position)
			end
		end,
	})
	Models.hitbox(parent.Collision, "CommsDeskHit", Vector3.new(7.05, 2.9, 2.8), Layout.at("Comms", -3, 1.45, 8.6))
	Chairs.place(m, parent.Collision, "CommsChairHit", Layout.at("Comms", -3, 0, 6) * CFrame.Angles(0, math.pi, 0))
	local set = Models.spawn(m, "Radio", Layout.at("Comms", 10.5, 2.4, 0) * east, { name = "Set" })
	body = Models.mesh(set, "Radio_RadioBody")
	StationBase.attach(body, {
		action = "주파수",
		hold = Balance.Forecast.hold,
		enabled = function()
			return State.get("ForecastOpen") == true
		end,
		onTrigger = function(p)
			-- 길게 누르면 주파수 맞추기 미니게임이 열린다. 결과는 TuneResult로 돌아온다.
			if pending[p] then
				return
			end
			pending[p] = os.clock()
			Ctx.Remotes.get("TuneOpen"):FireClient(p)
			task.delay(TUNE_TIMEOUT, function()
				if pending[p] then
					Radio.finish(p, 0)
				end
			end)
		end,
	})
end

function Radio.open()
	State.set("ForecastOpen", true)
	SoundLoops.add(body, "Static")
	body:SetAttribute("ArKind", "Forecast")
	game:GetService("CollectionService"):AddTag(body, "ArTag")
end

function Radio.close()
	table.clear(pending)
	State.set("ForecastOpen", false)
	SoundLoops.remove(body)
	game:GetService("CollectionService"):RemoveTag(body, "ArTag")
end

return Radio
