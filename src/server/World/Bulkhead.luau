--!strict
-- 허브 서쪽·동쪽 문의 격벽. 평소엔 판이 벽 안(문 위)에 들어가 있고, 옆 스위치 상자만 보인다.
-- 내리면 판이 문을 막고 충돌 상자가 생긴다. 판과 장식은 모두 0.15 이하로만 튀어나와 벽 안에서 가려진다.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local Models = require(script.Parent.Models)
local Layout = require(script.Parent.Layout)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local State = require(script.Parent.Parent.Needs.State)
local P = Ctx.Palette

local Bulkhead = {}
Bulkhead.Pulled = Ctx.Signal.new() -- (side: "West" | "East")

local PLATE_PARTS = { "Bulkhead_Plate", "Bulkhead_Stripe", "Bulkhead_Seam", "Bulkhead_Bolts", "Bulkhead_Wheel" }
local UP = Vector3.new(0, Layout.DOOR_H + 0.1, 0)
local SLAB = 20.21 -- 허브 벽 두께 가운데
local DROP = 1.2
local Players = game:GetService("Players")
local UNLOCK = { Vr = 2, Hatch = 3 } -- 문 이름 -> 열리는 일차

type Door = {
	model: Model,
	plate: { BasePart },
	home: { CFrame },
	light: BasePart,
	lever: BasePart,
	hit: BasePart?,
	centre: CFrame,
	sealed: boolean,
}
local doors: { [string]: Door } = {}

local function setLight(d: Door, sealed: boolean)
	d.light.Color = if sealed then P.Warn else P.Safe
end

function Bulkhead.build(parent: Model)
	local kitchen = Layout.rooms.Kitchen
	local specs: { [string]: { cf: CFrame, switch: boolean } } = {
		West = { cf = CFrame.new(-SLAB, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), switch = true },
		East = { cf = CFrame.new(SLAB, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), switch = true },
		-- 잠기는 문: 허브 북쪽(해치)과 주방 남쪽(실감실)
		Hatch = { cf = CFrame.new(0, 0, -(Layout.rooms.Hub.hz + 0.21)) * CFrame.Angles(0, math.pi, 0), switch = false },
		Vr = { cf = CFrame.new(kitchen.center + Vector3.new(0, 0, kitchen.hz + 0.21)), switch = false },
	}
	for side, spec in specs do
		local cf = spec.cf
		local m = Models.spawn(parent, "Bulkhead", cf, { name = "Bulkhead" .. side })
		local plate, home = {}, {}
		for _, name in PLATE_PARTS do
			local part = Models.mesh(m, name)
			table.insert(home, part.CFrame)
			part.CFrame += UP
			table.insert(plate, part)
		end
		local box = Models.mesh(m, "Bulkhead_Box")
		box.Name = "BulkheadBox" .. side
		local d: Door = {
			model = m,
			plate = plate,
			home = home,
			light = Models.mesh(m, "Bulkhead_Light"),
			lever = Models.mesh(m, "Bulkhead_Lever"),
			centre = cf,
			sealed = false,
		}
		doors[side] = d
		setLight(d, false)
		if not spec.switch then
			-- 잠긴 문 옆 상자: 누르면 아무 일도 없고, 언제 열리는지만 알려 준다.
			StationBase.attach(box, {
				action = "잠겨 있음",
				object = UNLOCK[side] .. "일차에 열림",
				hold = 0,
				enabled = function()
					return d.sealed
				end,
				onTrigger = function() end,
			})
			continue
		end
		StationBase.attach(box, {
			action = "격벽 내리기",
			object = "허브 격벽",
			hold = 1,
			enabled = function()
				return State.get("Breach") == side and not d.hit
			end,
			onTrigger = function()
				Bulkhead.Pulled:Fire(side)
			end,
		})
	end
end

-- 경보가 끝나면 격벽이 다시 열리기 전에도 조작 표시는 즉시 끈다.
function Bulkhead.markLever(side: string, active: boolean)
	local lever = doors[side].lever
	if active then
		lever:SetAttribute("ArKind", "Bulkhead")
		lever:AddTag("ArTag")
	else
		lever:RemoveTag("ArTag")
	end
end

function Bulkhead.isSealed(side: string): boolean
	local door = doors[side]
	return door ~= nil and door.sealed
end

function Bulkhead.lower(side: string)
	local d = doors[side]
	if not d or d.hit then
		return
	end
	setLight(d, true)
	d.sealed = true
	if RunService:IsRunning() then
		Cues.all("Bulkhead", d.centre.Position)
	end
	for i, part in d.plate do
		TweenService:Create(part, TweenInfo.new(DROP, Enum.EasingStyle.Quad), { CFrame = d.home[i] }):Play()
	end
	-- 판이 내려온 뒤에만 막는다. 그 사이 문턱을 지나던 사람은 지나간다.
	task.delay(DROP, function()
		if
			doors[side] == d
			and d.sealed
			and not d.hit
			and (d.plate[1].Position - d.home[1].Position).Magnitude < 0.05
		then
			d.hit = Models.hitbox(
				workspace.Shelter.Collision,
				"BulkheadHit" .. side,
				Vector3.new(6, 8, 0.5),
				d.centre * CFrame.new(0, 4, 0)
			)
		end
	end)
end

function Bulkhead.raise(side: string)
	local d = doors[side]
	if not d or not d.sealed then
		return
	end
	d.sealed = false
	if d.hit then
		d.hit:Destroy()
		d.hit = nil
	end
	setLight(d, false)
	if RunService:IsRunning() then
		Cues.all("Bulkhead", d.centre.Position)
	end
	for i, part in d.plate do
		TweenService:Create(part, TweenInfo.new(DROP, Enum.EasingStyle.Quad), { CFrame = d.home[i] + UP }):Play()
	end
end

-- 잠기는 구역 안쪽인지(월드 좌표). 갇히지 않게 잠그는 순간 허브로 옮기는 데 쓴다.
local INSIDE: { [string]: (Vector3) -> boolean } = {
	Vr = function(p)
		return p.Z > 12.3 and p.X > 29
	end,
	Hatch = function(p)
		return p.Z < -14.5
	end,
}
local HUB_SPAWN = Vector3.new(0, 3.5, 8)

local function evict(side: string)
	local inside = INSIDE[side]
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and inside(root.Position) then
			root.CFrame = CFrame.new(HUB_SPAWN)
		end
	end
end

-- 일차별 잠금: 해당 일차 전에는 닫혀 있고, 그날 새벽에 열린다. 열릴 때 이름을 돌려준다.
function Bulkhead.setDay(day: number): { string }
	local opened = {}
	for side, from in UNLOCK do
		local d = doors[side]
		if d then
			if day < from and not d.sealed then
				evict(side)
				Bulkhead.lower(side)
			elseif day >= from and d.sealed then
				Bulkhead.raise(side)
				if day == from then
					table.insert(opened, side)
				end
			end
		end
	end
	return opened
end

return Bulkhead
