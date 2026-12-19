--!strict
-- 은신처 배치 데이터: 방 7개와 복도 6개. 좌표는 모두 월드 기준이다.
-- 방위: N = -Z, S = +Z, E = +X, W = -X.
-- turn은 Blender 모델을 월드에 맞추는 회전이다(RoomEnd의 문은 +Z, RoomCorner의 문은 -X와 -Z가 기본).
local Layout = {}

export type Doors = { N: boolean?, S: boolean?, E: boolean?, W: boolean? }
export type Room = {
	name: string,
	label: string,
	model: string,
	turn: number,
	center: Vector3,
	hx: number,
	hz: number,
	h: number,
	doors: Doors,
}

Layout.WALL = 0.42 -- 벽 두께
Layout.DOOR_W = 6
Layout.DOOR_H = 8
Layout.CORRIDOR_W = 3 -- 복도 안쪽 반폭
Layout.GAP = 11 -- 방 안쪽 면 사이 거리

local PI = math.pi

Layout.rooms = {
	Hub = {
		name = "Hub",
		label = "거주실",
		model = "Hub",
		turn = 0,
		center = Vector3.new(0, 0, 0),
		hx = 20,
		hz = 14,
		h = 13.84,
		doors = { N = true, S = true, E = true, W = true },
	},
	Machine = {
		name = "Machine",
		label = "기계실",
		model = "RoomCorner",
		turn = PI,
		center = Vector3.new(-43, 0, 0),
		hx = 12,
		hz = 10,
		h = 10.8,
		doors = { E = true, S = true },
	},
	Water = {
		name = "Water",
		label = "하수처리실",
		model = "RoomEnd",
		turn = PI,
		center = Vector3.new(-43, 0, 31),
		hx = 12,
		hz = 10,
		h = 10.8,
		doors = { N = true },
	},
	Kitchen = {
		name = "Kitchen",
		label = "주방",
		model = "RoomCorner",
		turn = PI / 2,
		center = Vector3.new(41, 0, 0),
		hx = 10,
		hz = 12,
		h = 10.8,
		doors = { W = true, S = true },
	},
	Vr = {
		name = "Vr",
		label = "실감실",
		model = "RoomEnd",
		turn = PI,
		center = Vector3.new(41, 0, 33),
		hx = 12,
		hz = 10,
		h = 10.8,
		doors = { N = true },
	},
	Comms = {
		name = "Comms",
		label = "통신실",
		model = "RoomEnd",
		turn = PI,
		center = Vector3.new(0, 0, 35),
		hx = 12,
		hz = 10,
		h = 10.8,
		doors = { N = true },
	},
	Hatch = {
		name = "Hatch",
		label = "해치",
		model = "RoomEnd",
		turn = 0,
		center = Vector3.new(0, 0, -35),
		hx = 12,
		hz = 10,
		h = 10.8,
		doors = { S = true },
	},
} :: { [string]: Room }

Layout.order = { "Hub", "Machine", "Water", "Kitchen", "Vr", "Comms", "Hatch" }

-- 복도: Corridor 모델은 기본이 Z 방향이다. alongX면 90도 돌려 X 방향으로 놓는다.
Layout.corridors = {
	{ from = "Hub", to = "Machine", center = Vector3.new(-25.5, 0, 0), alongX = true },
	{ from = "Hub", to = "Kitchen", center = Vector3.new(25.5, 0, 0), alongX = true },
	{ from = "Hub", to = "Hatch", center = Vector3.new(0, 0, -19.5), alongX = false },
	{ from = "Hub", to = "Comms", center = Vector3.new(0, 0, 19.5), alongX = false },
	{ from = "Machine", to = "Water", center = Vector3.new(-43, 0, 15.5), alongX = false },
	{ from = "Kitchen", to = "Vr", center = Vector3.new(41, 0, 17.5), alongX = false },
}
Layout.CORRIDOR_LEN = 10.16
Layout.CORRIDOR_H = 8

-- 방 중심 좌표계를 월드 좌표로 바꾼다. 축은 월드와 같고 원점만 방 중심이다.
function Layout.at(room: string, x: number, y: number, z: number): CFrame
	return CFrame.new(Layout.rooms[room].center + Vector3.new(x, y, z))
end

-- 문 방위의 반대편에 있는 방과 라벨(문 위 표지용)
local OPPOSITE: { [string]: string } = { N = "S", S = "N", E = "W", W = "E" }
function Layout.neighbors(room: string): { [string]: Room }
	local out: { [string]: Room } = {}
	local r = Layout.rooms[room]
	for side in r.doors :: any do
		local best: Room? = nil
		local bestD = math.huge
		for _, other in Layout.rooms do
			if other.name ~= room and (other.doors :: any)[OPPOSITE[side]] then
				local d = other.center - r.center
				local fwd = (if side == "N" then -d.Z elseif side == "S" then d.Z elseif side == "E" then d.X else -d.X)
				local lat = (if side == "N" or side == "S" then math.abs(d.X) else math.abs(d.Z))
				if fwd > 0 and lat < 6 and fwd < bestD then
					best, bestD = other, fwd
				end
			end
		end
		if best then
			out[side] = best
		end
	end
	return out
end

return Layout
