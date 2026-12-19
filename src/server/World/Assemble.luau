--!strict
-- 월드를 만드는 빌더 목록. Play(Boot)와 편집 모드 미리보기(Preview)가 같은 목록을 쓴다.
local Room = require(script.Parent.Room)
local Gauges = require(script.Parent.Gauges)
local Clock = require(script.Parent.Clock)
local StoryBoard = require(script.Parent.StoryBoard)
local RoomProps = require(script.Parent.RoomProps)
local MessTable = require(script.Parent.MessTable)
local NeedStations = require(script.Parent.Parent.Stations.NeedStations)
local Radio = require(script.Parent.Parent.Stations.Radio)
local PowerPlant = require(script.Parent.Parent.Stations.PowerPlant)
local Tea = require(script.Parent.Parent.Healing.Tea)
local Meal = require(script.Parent.Parent.Healing.Meal)
local Plant = require(script.Parent.Parent.Healing.Plant)
local MusicBox = require(script.Parent.Parent.Healing.MusicBox)
local Hammock = require(script.Parent.Parent.Healing.Hammock)
local Cat = require(script.Parent.Parent.Healing.Cat)
local VrService = require(script.Parent.Parent.Xr.VrService)
local ArService = require(script.Parent.Parent.Xr.ArService)
local HoloTable = require(script.Parent.Parent.Xr.HoloTable)

local Assemble = {}

-- 빌더가 workspace에 만드는 최상위 모델. 다시 만들기 전에 지운다.
local ROOTS = { "Shelter", "VrWorlds" }

function Assemble.clear()
	for _, name in ROOTS do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
end

function Assemble.build(): Model
	Assemble.clear()
	local shelter = Room.build()
	Gauges.build(shelter, -14)
	Clock.build(shelter, -14)
	StoryBoard.build(shelter)
	NeedStations.build(shelter)
	PowerPlant.build(shelter)
	Radio.build(shelter)
	RoomProps.build(shelter)
	Tea.build(shelter)
	Meal.build(shelter)
	Plant.build(shelter)
	MusicBox.build(shelter)
	Hammock.build(shelter)
	MessTable.build(shelter)
	Cat.build(shelter)
	VrService.build(shelter)
	ArService.build(shelter)
	HoloTable.build(shelter)
	return shelter
end

return Assemble
