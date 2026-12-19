--!strict
-- 은신처: 방 7개와 복도 6개. 구조는 Blender 모델, 충돌은 보이지 않는 상자.
local CollectionService = game:GetService("CollectionService")
local Ctx = require(script.Parent.Parent.Core.Context)
local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)
local Models = require(script.Parent.Models)
local SoundLoops = require(script.Parent.SoundLoops)
local P = Ctx.Palette

local Room = {}

local T, DW, DH = Layout.WALL, Layout.DOOR_W, Layout.DOOR_H

-- 방위별 안쪽 법선과 문 위 표지의 회전. 표지 정면은 로컬 -Z.
local SIDES = {
	N = { normal = Vector3.new(0, 0, 1), face = CFrame.Angles(0, math.pi, 0) },
	S = { normal = Vector3.new(0, 0, -1), face = CFrame.new() },
	E = { normal = Vector3.new(-1, 0, 0), face = CFrame.Angles(0, math.pi / 2, 0) },
	W = { normal = Vector3.new(1, 0, 0), face = CFrame.Angles(0, -math.pi / 2, 0) },
}

-- 방 하나의 충돌: 바닥, 천장, 네 벽(문 자리는 비움).
local function roomCollision(c: Model, r: Layout.Room)
	local hx, hz, h = r.hx, r.hz, r.h
	local o = r.center
	local ex, ez = hx + T, hz + T
	Models.hitbox(c, r.name .. "Floor", Vector3.new(2 * ex, 2, 2 * ez), CFrame.new(o + Vector3.new(0, -0.95, 0)))
	Models.hitbox(c, r.name .. "Ceiling", Vector3.new(2 * ex, 2, 2 * ez), CFrame.new(o + Vector3.new(0, h + 1, 0)))
	for side, info in SIDES do
		local alongX = side == "N" or side == "S"
		local ext = if alongX then ex else hz
		local dist = if alongX then hz else hx
		local push = -info.normal * (dist + 0.5)
		local function wall(name: string, u0: number, u1: number, y0: number, y1: number)
			local len, mid, midY = u1 - u0, (u0 + u1) / 2, (y0 + y1) / 2
			local size = if alongX then Vector3.new(len, y1 - y0, 1) else Vector3.new(1, y1 - y0, len)
			local off = if alongX then Vector3.new(mid, midY, 0) else Vector3.new(0, midY, mid)
			Models.hitbox(c, r.name .. name .. side, size, CFrame.new(o + push + off))
		end
		if (r.doors :: any)[side] then
			wall("A", -ext, -DW / 2, 0, h)
			wall("B", DW / 2, ext, 0, h)
			wall("L", -DW / 2, DW / 2, DH, h)
		else
			wall("A", -ext, ext, 0, h)
		end
	end
end

-- 복도의 충돌: 바닥, 천장, 양옆 벽.
local function corridorCollision(c: Model, i: number, center: Vector3, alongX: boolean)
	local len, w, h = Layout.CORRIDOR_LEN, Layout.CORRIDOR_W, Layout.CORRIDOR_H
	local function box(name: string, across: number, y: number, acrossSize: number, ySize: number)
		local size = if alongX then Vector3.new(len, ySize, acrossSize) else Vector3.new(acrossSize, ySize, len)
		local off = if alongX then Vector3.new(0, y, across) else Vector3.new(across, y, 0)
		Models.hitbox(c, ("Corridor%d%s"):format(i, name), size, CFrame.new(center + off))
	end
	box("Floor", 0, -0.95, 2 * w + 2, 2)
	box("Ceiling", 0, h + 1, 2 * w + 2, 2)
	box("WallA", -(w + 0.5), h / 2, 1, h)
	box("WallB", w + 0.5, h / 2, 1, h)
end

local function collision(m: Model)
	local c = Build.model(m, "Collision")
	for _, name in Layout.order do
		roomCollision(c, Layout.rooms[name])
	end
	for i, cor in Layout.corridors do
		corridorCollision(c, i, cor.center, cor.alongX)
	end
	-- 탁자: 상판과 네 다리. 아래 TableZone은 진동 때 숨는 빈 공간이다.
	Models.hitbox(c, "TableTop", Vector3.new(9, 0.5, 5), CFrame.new(0, 3.5, -2))
	for _, dx in { -4.1, 4.1 } do
		for _, dz in { -1.9, 1.9 } do
			Models.hitbox(c, "TableLeg", Vector3.new(0.5, 3.3, 0.5), CFrame.new(dx, 1.65, -2 + dz))
		end
	end
end

-- 천장 램프. LampRig가 Lamp 태그를 보고 밝기를 정한다.
local function lamp(parent: Model, name: string, cf: CFrame, range: number)
	local l = Models.spawn(parent, "Lamp", cf, { name = name })
	local diffuser = Models.mesh(l, "Lamp_Diffuser")
	local light = Instance.new("PointLight")
	light.Range = range
	light.Brightness = 1.4
	light.Color = P.Fluorescent
	light.Shadows = true
	light.Parent = diffuser
	CollectionService:AddTag(diffuser, "Lamp")
	if name:match("Lamp1$") and not name:match("^Corridor") then
		SoundLoops.add(diffuser, "LampHum")
	end
end

-- 천장 I빔 두 개(거주실은 세 개)와 램프. 빔은 방 깊이에 맞춰 줄인다.
local function lighting(m: Model, r: Layout.Room)
	local scale = if r.name == "Hub" then 1 else (2 * r.hz * 0.97) / 28
	local beamY = r.h - 0.64 * scale
	local xs = if r.name == "Hub" then { -10, 0, 10 } else { -r.hx * 0.5, r.hx * 0.5 }
	for i, x in xs do
		local b = Models.spawn(m, "Beam", Layout.at(r.name, x, beamY, 0), { name = r.name .. "Beam" .. i })
		if scale ~= 1 then
			b:ScaleTo(scale)
		end
		lamp(m, r.name .. "Lamp" .. i, Layout.at(r.name, x, beamY - 1.2, 0), if r.name == "Hub" then 34 else 26)
	end
end

-- 문 위에 건너편 방 이름을 단다.
local function doorSigns(m: Model, r: Layout.Room)
	for side, other in Layout.neighbors(r.name) do
		local info = SIDES[side]
		local dist = if side == "N" or side == "S" then r.hz else r.hx
		local wallPos = r.center + -info.normal * dist
		local sign = Models.spawn(
			m,
			"Sign",
			CFrame.new(wallPos + Vector3.new(0, DH + 1.0, 0)) * info.face,
			{ name = r.name .. "To" .. other.name }
		)
		Build.stencil(Models.mesh(sign, "Sign_Plate"), other.label, Enum.NormalId.Front, P.Fluorescent, 0.5)
	end
end

-- 바닥 볼트와 벽 줄무늬는 쓰지 않는다. 모델에서 떼어 낸다.
local function stripPlain(shell: Model)
	for _, d in shell:GetDescendants() do
		if d:IsA("MeshPart") and (string.sub(d.Name, -6) == "_Bolts" or string.sub(d.Name, -7) == "_Stripe") then
			d:Destroy()
		end
	end
end

function Room.build(): Model
	local m = Build.model(workspace, "Shelter")
	collision(m)

	for _, name in Layout.order do
		local r = Layout.rooms[name]
		if name == "Hatch" then
			-- 천창과 흡기구가 뚫린 전용 벽체는 발전 설비와 한 세트다.
			local floor = Build.model(m, "HatchShell")
			Build.part(floor, "Floor", Vector3.new(2*r.hx, 0.4, 2*r.hz), Layout.at(name, 0, -0.2, 0), P.ConcreteDark, Enum.Material.Concrete, {CanCollide=false})
			for i, z in { -5, 5 } do
				lamp(m, "HatchLamp" .. i, Layout.at(name, 0, 10.1, z), 22)
			end
		else
			local shell =
				Models.spawn(m, r.model, CFrame.new(r.center) * CFrame.Angles(0, r.turn, 0), { name = name .. "Shell" })
			stripPlain(shell)
			lighting(m, r)
		end
		doorSigns(m, r)
	end

	for i, cor in Layout.corridors do
		local cf = CFrame.new(cor.center) * CFrame.Angles(0, if cor.alongX then math.pi / 2 else 0, 0)
		stripPlain(Models.spawn(m, "Corridor", cf, { name = "Corridor" .. i }))
		lamp(m, "CorridorLamp" .. i, cf * CFrame.new(0, Layout.CORRIDOR_H - 1.0, 0), 16)
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 0.2, 8)
	spawn.Position = Vector3.new(0, 0.1, 8)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = m

	Models.spawn(m, "Table", CFrame.new(0, 0, -2))
	local zone = Models.hitbox(m, "TableZone", Vector3.new(8, 3, 4), CFrame.new(0, 1.5, -2))
	zone.CanCollide = false

	local hatch = Layout.rooms.Hatch
	Models.spawn(m, "Hatch", Layout.at("Hatch", 0, 0, -hatch.hz) * CFrame.Angles(0, math.pi, 0))
	return m
end

return Room
