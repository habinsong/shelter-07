--!strict
-- 왼쪽 위 대피소 상태 카드: 왼쪽 좌우 화살표(< / >) 버튼으로 카드뷰를 여닫고 제목은 가운데에 둔다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shortage = require(ReplicatedStorage.Shared.Config.Balance).Shortage
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Cartoon = require(script.Parent.Cartoon)
local Icons = require(script.Parent.Icons)
local Settings = require(script.Parent.Parent.Senses.Settings)
local SettingsPanel = require(script.Parent.SettingsPanel)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local NeedsHud = {}

local ROWS = {
	{ key = "Air", name = "공기", color = C.air, shared = true },
	{ key = "Water", name = "물", color = C.water, shared = true },
	{ key = "Power", name = "전력", color = C.power, shared = true },
	{ key = "Warmth", name = "온기", color = C.warmth, shared = true },
	{ key = "Food", name = "식량", color = C.food, shared = true },
	{ key = "Carbon", name = "탄소", color = C.smoke, shared = true },
	{ key = "Health", name = "체력", color = C.red, shared = false },
	{ key = "Calm", name = "평온", color = C.sky, shared = false },
}
local LOW = 30
local WIDTH = Zones.LEFT_W
local ICON, ROW_H, HEAD, DIV_H = 24, 30, 38, 10
local CLOSED_W, CLOSED_H = 46, 38

type Row = {
	frame: Frame,
	track: Frame,
	fill: Frame,
	value: TextLabel,
	ring: UIStroke,
	low: boolean,
	base: Vector2,
}

function NeedsHud.start()
	local player = Root.me()
	local gui = Instance.new("ScreenGui")
	gui.Name = "NeedsHud"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 4
	gui.Parent = Root.gui()
	Zones.fit(gui)
	local state = ReplicatedStorage:WaitForChild("ShelterState")

	local expandedH = HEAD + #ROWS * ROW_H + DIV_H + 10
	local panel = Cartoon.box(gui, UDim2.fromOffset(WIDTH, expandedH), UDim2.fromOffset(12, 10), C.paper, 14, 2.5)
	panel.ClipsDescendants = true
	panel.Visible = false
	local panelStroke = panel:FindFirstChildOfClass("UIStroke") :: UIStroke

	local title = Cartoon.text(panel, "대피소 상태", 16, C.ink)
	title.Position = UDim2.fromOffset(0, 7)
	title.Size = UDim2.fromOffset(WIDTH, 24)
	title.TextXAlignment = Enum.TextXAlignment.Center

	local body = Instance.new("Frame")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(0, HEAD)
	body.Size = UDim2.fromOffset(WIDTH, expandedH - HEAD)
	body.Parent = panel

	local divider = Instance.new("Frame")
	divider.BackgroundColor3 = C.paperDim
	divider.BorderSizePixel = 0
	divider.Position = UDim2.fromOffset(12, 6 * ROW_H + 3)
	divider.Size = UDim2.fromOffset(WIDTH - 24, 2)
	divider.Parent = body

	local rows: { [string]: Row } = {}
	for i, r in ROWS do
		local extra = if i > 6 then DIV_H else 0
		local base = Vector2.new(10, (i - 1) * ROW_H + extra)
		local frame = Instance.new("Frame")
		frame.BackgroundTransparency = 1
		frame.Position = UDim2.fromOffset(base.X, base.Y)
		frame.Size = UDim2.fromOffset(WIDTH - 20, ROW_H)
		frame.Parent = body

		local icon = Icons.draw(frame, r.key, ICON, r.color)
		icon.Position = UDim2.fromOffset(0, (ROW_H - ICON) // 2)
		local ring = icon:FindFirstChildOfClass("UIStroke") :: UIStroke

		local nameLabel = Cartoon.text(frame, r.name, 14, C.ink)
		nameLabel.FontFace = Type.body
		nameLabel.Position = UDim2.fromOffset(ICON + 6, 0)
		nameLabel.Size = UDim2.fromOffset(34, ROW_H)
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left

		local track = Instance.new("Frame")
		track.Position = UDim2.fromOffset(ICON + 42, (ROW_H - 12) // 2)
		track.Size = UDim2.fromOffset(104, 12)
		track.BackgroundColor3 = C.ink
		track.BorderSizePixel = 0
		track.ClipsDescendants = true
		track.Parent = frame
		Cartoon.round(track, 6)
		Cartoon.outline(track, 1.5)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(0.7, 1)
		fill.BackgroundColor3 = r.color
		fill.BorderSizePixel = 0
		fill.Parent = track
		Cartoon.round(fill, 6)

		local value = Cartoon.text(frame, "", 15, C.ink)
		value.Position = UDim2.fromOffset(ICON + 150, 0)
		value.Size = UDim2.fromOffset(34, ROW_H)
		value.TextXAlignment = Enum.TextXAlignment.Right

		rows[r.key] = {
			frame = frame,
			track = track,
			fill = fill,
			value = value,
			ring = ring,
			low = false,
			base = base,
		}
	end

	local collapsed = false
	Zones.onResize(function(vp)
		panel.Position = UDim2.fromOffset(12, if vp.X < Zones.COMPACT_W then 82 else 10)
	end)
	local function syncAlertBorder()
		local anyLow = false
		for _, e in rows do
			if e.low then
				anyLow = true
				break
			end
		end
		panelStroke.Color = if collapsed and anyLow then C.red else C.ink
	end

	local toggle: TextButton
	local setup = Cartoon.button(
		panel,
		"설정",
		C.paperDim,
		UDim2.fromOffset(44, 26),
		UDim2.fromOffset(WIDTH - 54, 6),
		SettingsPanel.toggle
	)
	setup.TextSize = 13
	setup.ZIndex = 3
	local function applyState(instant: boolean)
		toggle.Text = if collapsed then ">" else "<"
		setup.Visible = not collapsed
		local targetSize = if collapsed
			then UDim2.fromOffset(CLOSED_W, CLOSED_H)
			else UDim2.fromOffset(WIDTH, expandedH)
		if instant then
			panel.Size = targetSize
			title.Visible = not collapsed
			body.Visible = not collapsed
		else
			if not collapsed then
				title.Visible = true
				body.Visible = true
			end
			local tw = TweenService:Create(panel, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Size = targetSize })
			tw:Play()
			if collapsed then
				tw.Completed:Once(function()
					if collapsed then
						title.Visible = false
						body.Visible = false
					end
				end)
			end
		end
		syncAlertBorder()
	end

	toggle = Cartoon.button(panel, "<", C.paperDim, UDim2.fromOffset(26, 26), UDim2.fromOffset(10, 6), function()
		collapsed = not collapsed
		applyState(false)
	end)
	toggle.TextSize = 18
	toggle.ZIndex = 3
	applyState(true)

	local function apply(key: string, v: number, color: Color3)
		local e = rows[key]
		TweenService:Create(e.fill, TweenInfo.new(0.2), { Size = UDim2.fromScale(math.clamp(v / 100, 0, 1), 1) }):Play()
		-- 체력 피해가 시작된 수치가 반올림으로 20으로 보이지 않게 한다.
		local rounded = math.floor(v + 0.5)
		if Shortage.needs[key] and v < Shortage.threshold then
			rounded = math.min(rounded, Shortage.threshold - 1)
		end
		e.value.Text = if key ~= "Carbon" and v > 0 and v < 0.5 then "<1" else tostring(rounded)
		e.low = if key == "Carbon" then v > 100 - LOW else v < LOW
		e.fill.BackgroundColor3 = if e.low then C.red else color
		e.value.TextColor3 = if e.low then C.red else C.ink
		e.ring.Color = if e.low then C.red else C.ink
		e.ring.Thickness = if e.low then 3.5 else 2
		syncAlertBorder()
	end
	for _, r in ROWS do
		local src: Instance = if r.shared then state else player
		local function refresh()
			apply(r.key, src:GetAttribute(r.key) or 0, r.color)
		end
		src:GetAttributeChangedSignal(r.key):Connect(refresh)
		refresh()
	end

	RunService.Heartbeat:Connect(function()
		if collapsed then
			return
		end
		local t = os.clock()
		for _, e in rows do
			local x = if e.low then math.sin(t * 40) * 2 * Settings.shake else 0
			e.frame.Position = UDim2.fromOffset(e.base.X + x, e.base.Y)
		end
	end)

	local function sync()
		local active = state:GetAttribute("RunActive") == true
		if active and not panel.Visible then
			collapsed = false
			applyState(true)
		end
		panel.Visible = active
	end
	state:GetAttributeChangedSignal("RunActive"):Connect(sync)
	sync()
end

return NeedsHud
