--!strict
-- 서버 진입점: 월드를 만들고 서비스를 연결한다. 로직은 각 모듈에 있다.
local Players = game:GetService("Players")
local Ctx = require(script.Parent.Core.Context)
local State = require(script.Parent.Needs.State)
local PlayerNeeds = require(script.Parent.Needs.PlayerNeeds)
local RunController = require(script.Parent.Core.RunController)
local Assemble = require(script.Parent.World.Assemble)
local Gauges = require(script.Parent.World.Gauges)
local LampRig = require(script.Parent.World.LampRig)
local NeedStations = require(script.Parent.Stations.NeedStations)
local PowerPlant = require(script.Parent.Stations.PowerPlant)
local StationBase = require(script.Parent.Stations.StationBase)
local HoloTable = require(script.Parent.Xr.HoloTable)
local Party = require(script.Parent.Team.Party)
local Look = require(script.Parent.Team.Look)
local Downed = require(script.Parent.Team.Downed)

Players.CharacterAutoLoads = true
RunController.init()

Assemble.build()
Look.start()
Party.start(RunController.start)
Downed.start()

local function onPlayer(p: Player)
	p:SetAttribute("InRun", false)
	PlayerNeeds.init(p)
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	onPlayer(p)
end

-- 월드 표시 갱신(4Hz). 판 밖에서도 돈다.
local n = 0
while true do
	task.wait(0.25)
	n += 1
	Gauges.update()
	LampRig.update()
	NeedStations.update()
	PowerPlant.update()
	StationBase.refresh()
	if n % 4 == 0 then
		HoloTable.update()
	end
end
