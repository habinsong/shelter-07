--!strict
-- 벽 압력계 6개(마지막은 탄소). 수치를 숫자가 아니라 바늘 각도로 보여준다.
local Ctx = require(script.Parent.Parent.Core.Context)
local Build = require(script.Parent.Build)
local Models = require(script.Parent.Models)
local State = require(script.Parent.Parent.Needs.State)
local P = Ctx.Palette

local LABELS =
	{ Air = "공기", Water = "물", Power = "전력", Warmth = "온기", Food = "식량", Carbon = "탄소" }
local ORDER = { "Air", "Water", "Power", "Warmth", "Food", "Carbon" }
-- 북쪽 벽 폭 40 중 가운데 출입구(±3)와 스위치(±4.2~6.8)를 피해 좌 3, 우 3
local X = { -17.5, -13.5, -9.5, 9.5, 13.5, 17.5 }

local Gauges = {}
local TURN = CFrame.Angles(0, math.pi, 0)
local needles: { [string]: (angleCcw: number) -> () } = {}
local faces: { BasePart } = {}
local DIM = P.Fluorescent:Lerp(P.ConcreteDark, 0.8) -- 정전엔 바늘판도 어두워진다

function Gauges.build(parent: Model, z: number)
	local m = Build.model(parent, "Gauges")
	for i, name in ORDER do
		local cx = X[i]
		local gauge = Models.spawn(m, "Gauge", CFrame.new(cx, 7.2, z) * TURN, { name = name .. "Gauge" })
		needles[name] = Models.needle(gauge, "Gauge_Needle")
		table.insert(faces, Models.mesh(gauge, "Gauge_Face"))
		local sign = Models.spawn(m, "Sign", CFrame.new(cx, 4.9, z) * TURN, { name = name .. "Sign" })
		Build.stencil(Models.mesh(sign, "Sign_Plate"), LABELS[name], Enum.NormalId.Front, P.Fluorescent, 0.5)
	end
end

function Gauges.update()
	local dark = State.get("Blackout") == true
	for _, face in faces do
		face.Color = if dark then DIM else P.Fluorescent
	end
	for name, setNeedle in needles do
		local v: number = State.get(name) or 0
		if name == "Carbon" then
			v = 100 - v -- 탄소는 높을수록 나쁘다. 다른 계기처럼 빨간 구간(왼쪽)이 나쁜 쪽이 되게 뒤집는다.
		end
		setNeedle(math.rad(120 - 240 * (v / 100)))
	end
end

return Gauges
