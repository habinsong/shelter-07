--!strict
-- 비어 보이던 방의 벽을 채우는 소품: 기계실·정수실 배관 랙, 탈출구 방 사물함.
local Build = require(script.Parent.Build)
local Models = require(script.Parent.Models)
local Layout = require(script.Parent.Layout)
local Bulkhead = require(script.Parent.Bulkhead)

local RoomProps = {}

local FACE_WEST = CFrame.Angles(0, -math.pi / 2, 0) -- 서쪽 벽에 등을 대고 +X(방 안)를 본다
local FACE_EAST = CFrame.Angles(0, math.pi / 2, 0)
local FACE_SOUTH = CFrame.Angles(0, math.pi, 0) -- 북쪽 벽에 등을 대고 +Z(방 안)를 본다

local function rack(m: Model, hit: Instance, room: string, x: number, z: number, rot: CFrame)
	Models.spawn(m, "PipeRack", Layout.at(room, x, 0, z) * rot)
	Models.hitbox(hit, "PipeRackHit", Vector3.new(8, 6.3, 1.2), Layout.at(room, x, 3.15, z) * rot)
end

local function lockers(m: Model, hit: Instance, room: string, x: number, z: number, rot: CFrame)
	Models.spawn(m, "Lockers", Layout.at(room, x, 0, z) * rot)
	Models.hitbox(hit, "LockersHit", Vector3.new(5.4, 6.3, 1.5), Layout.at(room, x, 3.15, z) * rot)
end

function RoomProps.build(parent: Model)
	local m = Build.model(parent, "RoomProps")
	local hit = parent.Collision
	rack(m, hit, "Machine", -2, -9.4, FACE_SOUTH)
	rack(m, hit, "Water", 0, 9.4, CFrame.new())
	lockers(m, hit, "Hatch", -11.2, -2.5, FACE_WEST)
	lockers(m, hit, "Hatch", 11.2, -2.5, FACE_EAST)
	-- 거주실 동·서 벽: 출입구(z ±3) 양옆
	rack(m, hit, "Hub", -19.4, -7, FACE_WEST)
	lockers(m, hit, "Hub", -19.2, 7, FACE_WEST)
	lockers(m, hit, "Hub", 19.2, -7, FACE_EAST)
	rack(m, hit, "Hub", 19.4, 7, FACE_EAST)
	Bulkhead.build(m)
end

return RoomProps
