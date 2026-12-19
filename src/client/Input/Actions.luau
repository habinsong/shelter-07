--!strict
-- Input Action System: 시점 전환, VR 벗기. 키보드와 패드를 한 액션에 묶는다.
local Players = game:GetService("Players")
local Actions = {}

local function bind(action: InputAction, ...: Enum.KeyCode)
	for _, k in { ... } do
		local b = Instance.new("InputBinding")
		b.KeyCode = k
		b.Parent = action
	end
end

function Actions.start(onToggleView: () -> (), onCancel: () -> ())
	local ctx = Instance.new("InputContext")
	ctx.Name = "SixtyInput"
	ctx.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local toggle = Instance.new("InputAction")
	toggle.Name = "ToggleView"
	toggle.Type = Enum.InputActionType.Bool
	toggle.Parent = ctx
	bind(toggle, Enum.KeyCode.V, Enum.KeyCode.ButtonR3)
	toggle.Pressed:Connect(onToggleView)

	local cancel = Instance.new("InputAction")
	cancel.Name = "Cancel"
	cancel.Type = Enum.InputActionType.Bool
	cancel.Parent = ctx
	bind(cancel, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
	cancel.Pressed:Connect(onCancel)
	return ctx
end

return Actions
