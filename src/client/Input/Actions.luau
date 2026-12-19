--!strict
-- Input Action System 묶음: 키보드와 패드 키를 한 액션에 묶는다. 채팅창에 글을 쓰는 동안에는 반응하지 않는다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Actions = {}

local SINK_PRIORITY = 3000 -- 기본 조작(점프 등)보다 먼저 받아서 막는 순위

-- 입력 묶음 하나를 만든다. sink면 같은 키를 쓰는 기본 조작이 함께 눌리지 않는다.
function Actions.context(name: string, sink: boolean?): InputContext
	local ctx = Instance.new("InputContext")
	ctx.Name = name
	if sink then
		ctx.Priority = SINK_PRIORITY
		ctx.Sink = true
	end
	-- 편집 모드 미리보기에는 PlayerGui가 없다. 부모 없이 두면 입력을 받지 않는다.
	if RunService:IsRunning() then
		ctx.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	return ctx
end

function Actions.bind(ctx: InputContext, name: string, keys: { Enum.KeyCode }, onPress: () -> ())
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	for _, k in keys do
		local b = Instance.new("InputBinding")
		b.KeyCode = k
		b.Parent = action
	end
	action.Parent = ctx
	action.Pressed:Connect(function()
		if not UserInputService:GetFocusedTextBox() then
			onPress()
		end
	end)
end

-- 지금 주로 쓰는 입력 장치. 안내 문구와 터치 버튼 표시에 쓴다.
function Actions.device(): "Touch" | "Gamepad" | "Keyboard"
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return "Touch"
	elseif input == Enum.PreferredInput.Gamepad then
		return "Gamepad"
	end
	return "Keyboard"
end

function Actions.onDevice(fn: () -> ())
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(fn)
end

function Actions.start(onToggleView: () -> (), onCancel: () -> (), onSettings: () -> ())
	local ctx = Actions.context("SixtyInput")
	Actions.bind(ctx, "ToggleView", { Enum.KeyCode.V, Enum.KeyCode.ButtonR3 }, onToggleView)
	Actions.bind(ctx, "Cancel", { Enum.KeyCode.Q, Enum.KeyCode.ButtonB }, onCancel)
	Actions.bind(ctx, "Menu", { Enum.KeyCode.M, Enum.KeyCode.DPadUp }, onSettings)
end

return Actions
