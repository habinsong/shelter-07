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
		for _, value in { 0, 100 } do
			local x = if value == 0 then -0.94 else 0.94
			local mark = Build.part(
				gauge,
				"Scale" .. value,
				Vector3.new(0.75, 0.32, 0.015),
				CFrame.new(cx + x, 6.36, z + 0.237) * TURN,
				P.Fluorescent,
				nil,
				{ CanCollide = false, Transparency = 1 }
			)
			mark.CanQuery = false
			Build.stencil(mark, tostring(value), Enum.NormalId.Front, P.Rubber, 0.28)
		end
		-- 탄소의 위험 구간만 오른쪽으로 옮긴다. 바늘 방향은 전 계기 공통이다.
		if name == "Carbon" then
			for _, partName in { "Gauge_Ticks", "Gauge_TicksLow" } do
				local ticks = Models.mesh(gauge, partName)
				local axis = CFrame.new(cx, 7.2, ticks.Position.Z)
				ticks.CFrame = axis * CFrame.Angles(0, math.pi, 0) * axis:ToObjectSpace(ticks.CFrame)
			end
		end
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
		local v = math.clamp(State.get(name) or Ctx.Balance.Start[name] or 0, 0, 100)
		-- Models.needle은 정면 기준 반시계 각도다. 8시 → 12시 → 4시.
		setNeedle(math.rad(120 - 240 * (v / 100)))
	end
end

return Gauges
