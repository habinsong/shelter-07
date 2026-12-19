--!strict
-- 터치로 조작할 때의 시점 전환·VR 해제 버튼. 키보드나 패드를 쓰면 숨고, 진행 중에만 보인다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Actions = require(script.Parent.Parent.Input.Actions)
local Cartoon = require(script.Parent.Cartoon)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local ViewButton = {}

function ViewButton.start(onPress: () -> (), onCancel: () -> ())
	local gui = Instance.new("ScreenGui")
	gui.Name = "TouchButtons"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 4
	gui.Parent = Root.gui()
	local state = ReplicatedStorage:WaitForChild("ShelterState")

	local function make(text: string, fill: Color3, fn: () -> ()): TextButton
		local b = Cartoon.button(gui, text, fill, UDim2.fromOffset(92, 42), UDim2.new(1, -14, 1, -150), fn)
		b.AnchorPoint = Vector2.new(1, 1)
		b.TextSize = 16
		return b
	end

	local viewBtn = make("시점 전환", C.header, onPress)
	local cancel = make("VR 벗기", C.red, onCancel)

	Zones.onResize(function(vp)
		local short = vp.Y < 460
		local baseY = if short then -118 else -150
		viewBtn.Position = UDim2.new(1, -14, 1, baseY)
		cancel.Position = UDim2.new(1, -14, 1, baseY - 50)
	end)

	local function sync()
		local active = state:GetAttribute("RunActive") == true and Actions.device() == "Touch"
		local inVr = Root.me():GetAttribute("InVr") == true
		viewBtn.Visible = active and not inVr
		cancel.Visible = active and inVr
	end
	state:GetAttributeChangedSignal("RunActive"):Connect(sync)
	Root.me():GetAttributeChangedSignal("InVr"):Connect(sync)
	Actions.onDevice(sync)
	sync()
end

return ViewButton
