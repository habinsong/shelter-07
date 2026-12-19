--!strict
-- 남벽을 바라보는 사람의 왼쪽이 월드 +X다. 방의 폭은 글자가 들어가도록 정리하고,
-- 그 안의 설비와 사람은 방의 실제 좌표 비율로 배치한다.
local Layout = require(script.Parent.Parent.World.Layout)
local Type = require(game:GetService("ReplicatedStorage").Shared.Config.Typography)

local Plan = {}
Plan.width, Plan.height = 610, 410
local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local BACK, FLOOR, WALL = hex("101E26"), hex("253D49"), hex("A7C3CC")
local INK, FAINT = hex("F1F6F6"), hex("A6BDC5")
local LIVE, RED, LOW = hex("C2E450"), hex("FF806E"), hex("FFD171")
Plan.live, Plan.red, Plan.low = LIVE, RED, LOW

type Rect = { x: number, y: number, w: number, h: number }
local rooms: { [string]: Rect } = {}
local lanes: { [string]: Rect } = {}
for key, room in Layout.rooms do
	local cx, cz = math.sign(room.center.X), math.sign(room.center.Z)
	local w = if key == "Hub" then 190 elseif cx == 0 then 158 else 146
	local h = if key == "Hub" then 110 elseif cz == 0 then 96 else 82
	rooms[key] = { x = 305 - cx * 213 - w / 2, y = 228 + cz * 123 - h / 2, w = w, h = h }
end

function Plan.point(pos: Vector3): (Vector2?, string?)
	for _, key in Layout.order do
		local room, box = Layout.rooms[key], rooms[key]
		local d = pos - room.center
		if math.abs(d.X) <= room.hx and math.abs(d.Z) <= room.hz then
			local x = box.x + box.w / 2 - d.X / room.hx * (box.w / 2 - 5)
			local y = box.y + box.h / 2 + d.Z / room.hz * (box.h / 2 - 5)
			return Vector2.new(x, y), key
		end
	end
	for _, lane in Layout.corridors do
		local d = pos - lane.center
		local along = if lane.alongX then d.X else d.Z
		local across = if lane.alongX then d.Z else d.X
		if math.abs(along) <= Layout.GAP / 2 and math.abs(across) <= Layout.CORRIDOR_W then
			local bridge = lanes[lane.to]
			if lane.alongX then
				return Vector2.new(bridge.x + bridge.w * (0.5 - along / Layout.GAP), bridge.y + bridge.h / 2), nil
			end
			return Vector2.new(bridge.x + bridge.w / 2, bridge.y + bridge.h * (0.5 + along / Layout.GAP)), nil
		end
	end
	return nil, nil
end

local function rect(parent: Instance, name: string, x: number, y: number, w: number, h: number, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.Parent = parent
	return f
end

local function label(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number
): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.FontFace = Type.stencil
	l.TextColor3 = INK
	l.TextSize = size
	l.Text = ""
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
	l.Parent = parent
	return l
end

local gates: { [string]: Frame } = {}
local SIDES: { [string]: string } = { Machine = "West", Kitchen = "East", Hatch = "Hatch", Vr = "Vr" }
local function passage(bg: Frame, lane: { from: string, to: string, alongX: boolean })
	local a, b = rooms[lane.from], rooms[lane.to]
	local x, y = a.x + a.w / 2, a.y + a.h / 2
	local horizontal = lane.alongX
	local w, h = 26, 26
	if horizontal then
		y -= h / 2
		x = math.min(a.x + a.w, b.x + b.w)
		w = math.max(a.x, b.x) - x
	else
		x -= w / 2
		y = math.min(a.y + a.h, b.y + b.h)
		h = math.max(a.y, b.y) - y
	end
	lanes[lane.to] = { x = x, y = y, w = w, h = h }
	local bridge = rect(bg, lane.from .. "To" .. lane.to, x, y, w, h, WALL)
	if horizontal then
		rect(bridge, "Passage", -4, 3, w + 8, h - 6, FLOOR)
	else
		rect(bridge, "Passage", 3, -4, w - 6, h + 8, FLOOR)
	end
	local side = SIDES[lane.to]
	if side then
		local gate = rect(bridge, "Gate", 0, 0, w, h, BACK)
		gate.Visible = false
		for _, offset in { -5, 1 } do
			if horizontal then
				rect(gate, "Bar", w / 2 + offset, -2, 4, h + 4, RED)
			else
				rect(gate, "Bar", -2, h / 2 + offset, w + 4, 4, RED)
			end
		end
		gates[side] = gate
	end
end

type Box = { wall: Frame, floor: Frame, name: TextLabel, detail: TextLabel }
local boxes: { [string]: Box } = {}
local tabs: { TextLabel } = {}
local summary: TextLabel
local secondary: TextLabel

function Plan.build(screen: BasePart, names: { string })
	local gui = Instance.new("SurfaceGui")
	gui.Name = "HoloMap"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(Plan.width * 2, Plan.height * 2)
	gui.LightInfluence = 0
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = screen
	local bg = rect(gui, "Plan", 0, 0, Plan.width, Plan.height, BACK)
	local scale = Instance.new("UIScale")
	scale.Scale = 2
	scale.Parent = bg
	for x = 5, Plan.width, 25 do
		rect(bg, "Grid", x, 48, 0.5, 362, hex("1C313A"))
	end
	for y = 53, Plan.height, 25 do
		rect(bg, "Grid", 0, y, Plan.width, 0.5, hex("1C313A"))
	end
	local bar = rect(bg, "Modes", 0, 0, 610, 48, hex("172D38"))
	for i, title in names do
		local tab = label(bar, "Mode" .. i, (i - 1) * 204, 0, 202, 48, 22)
		tab.Text = title
		tabs[i] = tab
	end
	summary = label(bg, "Summary", 12, 64, 160, 82, 20)
	secondary = label(bg, "Secondary", 438, 64, 160, 82, 20)
	for key, b in rooms do
		local wall = rect(bg, key, b.x, b.y, b.w, b.h, WALL)
		local floor = rect(wall, "Floor", 3, 3, b.w - 6, b.h - 6, FLOOR)
		local title = label(wall, "Room", 0, 0, b.w, 30, 22)
		title.Text = Layout.rooms[key].label
		local detail = label(wall, "Detail", 0, 0, b.w, 24, 17)
		boxes[key] = { wall = wall, floor = floor, name = title, detail = detail }
	end
	gates = {}
	for _, lane in Layout.corridors do
		passage(bg, lane)
	end
end

function Plan.header(mode: number, accent: Color3, left: string, right: string, danger: boolean, low: Color3?)
	for i, tab in tabs do
		tab.BackgroundTransparency = if mode == i then 0 else 1
		tab.BackgroundColor3 = accent
		tab.TextColor3 = if mode == i then BACK else FAINT
	end
	summary.Text, secondary.Text = left, right
	summary.TextColor3 = if danger then RED else INK
	secondary.TextColor3 = low or INK
end

function Plan.gate(side: string, sealed: boolean)
	gates[side].Visible = sealed
end

function Plan.room(key: string, text: string, accent: Color3?, muted: boolean)
	local box, r = boxes[key], rooms[key]
	local danger = accent == RED
	box.wall.BackgroundColor3 = accent or (if muted then hex("57717C") else WALL)
	box.floor.BackgroundColor3 = if danger
		then hex("542826")
		elseif muted then hex("192D36")
		elseif accent == LIVE then hex("29463D")
		else FLOOR
	box.name.TextColor3 = if muted then FAINT else INK
	local _, breaks = text:gsub("\n", "")
	local h = if text == "" then 0 else 22 * (1 + breaks)
	local y = math.floor((r.h - 30 - h) / 2)
	box.name.Position = UDim2.fromOffset(0, y)
	box.detail.Position = UDim2.fromOffset(0, y + 30)
	box.detail.Size = UDim2.fromOffset(r.w, h)
	box.detail.TextColor3 = accent or hex("C4DCE5")
	box.detail.Text = text
end

return Plan
