--!strict
-- 감각 설정 한 장: 소리, 진동, 화면 흔들림을 끔/약하게/보통으로 고른다(PRD 06-ui-ux/accessibility.md).
-- 여는 곳: 첫 화면 버튼, 대피소 상태 카드의 버튼, M 키와 패드 위쪽 방향 버튼.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Haptics = require(script.Parent.Parent.Senses.Haptics)
local Settings = require(script.Parent.Parent.Senses.Settings)
local Shake = require(script.Parent.Parent.Senses.Shake)
local Actions = require(script.Parent.Parent.Input.Actions)
local Cartoon = require(script.Parent.Cartoon)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local SettingsPanel = {}

local LEVELS = { "끔", "약하게", "보통" }
local ROWS: { { key: string, name: string, values: { number }, try: (() -> ())? } } = {
	{ key = "sound", name = "소리", values = { 0, 0.5, 1 } },
	{
		key = "intensity",
		name = "진동",
		values = { 0, 0.35, 0.7 },
		try = function()
			Haptics.play("Pulse")
		end,
	},
	{
		key = "shake",
		name = "흔들림",
		values = { 0, 0.5, 1 },
		try = function()
			Shake.add(0.03, 0.5, 22)
		end,
	},
}
local W, HEAD, ROW_H = 332, 44, 54
local H = HEAD + 12 + #ROWS * ROW_H + 4
local BTN_W, BTN_H, GAP = 72, 44, 10

local card: Frame? = nil

function SettingsPanel.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SettingsPanel"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 9
	gui.Parent = Root.gui()

	local f = Cartoon.box(gui, UDim2.fromOffset(W, H), UDim2.fromScale(0.5, 0.5), C.paper, 14, 2.5)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Visible = false
	Zones.fitBox(f, W, H, 24, 24, true)
	card = f

	local bar = Cartoon.headerBar(f, HEAD, 14)
	local head = Cartoon.text(bar, "설정", 20, Color3.new(1, 1, 1))
	head.Position = UDim2.fromOffset(16, 0)
	head.Size = UDim2.fromOffset(120, HEAD)
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.ZIndex = 2
	local close = Cartoon.button(bar, "닫기", C.off, UDim2.fromOffset(64, 32), UDim2.new(1, -74, 0, 6), function()
		SettingsPanel.toggle()
	end)
	close.TextSize = 15
	close.ZIndex = 2
	close.Modal = true -- 1인칭에서도 마우스를 풀어 누를 수 있게 한다

	for i, row in ROWS do
		local y = HEAD + 12 + (i - 1) * ROW_H
		local name = Cartoon.text(f, row.name, 16, C.ink)
		name.Position = UDim2.fromOffset(16, y)
		name.Size = UDim2.fromOffset(60, BTN_H)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local buttons: { TextButton } = {}
		local function mark()
			for n, b in buttons do
				Cartoon.setButton(b, if (Settings :: any)[row.key] == row.values[n] then C.sun else C.paperDim)
			end
		end
		for n, text in LEVELS do
			local b = Cartoon.button(
				f,
				text,
				C.paperDim,
				UDim2.fromOffset(BTN_W, BTN_H),
				UDim2.fromOffset(80 + (n - 1) * (BTN_W + GAP), y),
				function()
					Settings.set(row.key, row.values[n])
					mark()
					if row.try then
						row.try()
					end
				end
			)
			b.TextSize = 15
			buttons[n] = b
		end
		mark()
	end
end

function SettingsPanel.toggle()
	local f = card
	if not f then
		return
	end
	f.Visible = not f.Visible
	if RunService:IsRunning() and Actions.device() == "Gamepad" then
		if f.Visible then
			GuiService:Select(f)
		else
			GuiService.SelectedObject = nil
		end
	end
end

return SettingsPanel
