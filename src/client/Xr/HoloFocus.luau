--!strict
-- 벽의 실제 화면을 바라보므로 확대 중에도 팀의 모드 전환과 핀이 그대로 보인다.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HoloFocus = {}

function HoloFocus.start()
	local me = Players.LocalPlayer
	local state = ReplicatedStorage:WaitForChild("ShelterState")
	local release: (() -> ())? = nil

	local function attach(screen: Instance)
		if not screen:IsA("BasePart") then
			return
		end
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 9
		click.Parent = screen
		click.MouseClick:Connect(function(player)
			if player ~= me then
				return
			end
			if release then
				release()
				return
			end
			local cam = workspace.CurrentCamera
			local character = me.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if
				not cam
				or not character
				or not root
				or not root:IsA("BasePart")
				or cam.CameraType == Enum.CameraType.Scriptable
			then
				return
			end
			local start = root.Position
			local function available()
				return state:GetAttribute("RunActive")
					and me:GetAttribute("InRun")
					and not me:GetAttribute("InVr")
					and not me:GetAttribute("Downed")
					and character == me.Character
					and root.Parent
					and screen:IsDescendantOf(workspace)
					and workspace.CurrentCamera == cam
					and (root.Position - start).Magnitude < 0.6
			end
			if not available() then
				return
			end
			local oldType, oldView, oldFocus = cam.CameraType, cam.CFrame, cam.Focus
			local hidden: { [BasePart]: number } = {}
			for _, p in character:GetDescendants() do
				if p:IsA("BasePart") then
					hidden[p] = p.LocalTransparencyModifier
					p.LocalTransparencyModifier = 1
				end
			end
			local render: RBXScriptConnection
			local cancel: RBXScriptConnection
			local function close()
				render:Disconnect()
				cancel:Disconnect()
				release = nil
				for part, alpha in hidden do
					if part.Parent then
						part.LocalTransparencyModifier = alpha
					end
				end
				if cam == workspace.CurrentCamera then
					cam.CFrame, cam.Focus = oldView, oldFocus
					cam.CameraType = oldType
				end
			end
			release = close
			cam.CameraType = Enum.CameraType.Scriptable
			cam.Focus = screen.CFrame
			render = RunService.RenderStepped:Connect(function()
				if not available() then
					close()
					return
				end
				local size = cam.ViewportSize
				local height = math.max(screen.Size.Y / 0.69, screen.Size.X / 0.88 * size.Y / math.max(size.X, 1))
				local distance = height / (2 * math.tan(math.rad(cam.FieldOfView / 2)))
				cam.CFrame = screen.CFrame * CFrame.new(0, 0, distance)
			end)
			cancel = UserInputService.InputBegan:Connect(function(input)
				if
					input.KeyCode == Enum.KeyCode.Q
					or input.KeyCode == Enum.KeyCode.ButtonB
					or input.KeyCode == Enum.KeyCode.V
					or input.KeyCode == Enum.KeyCode.ButtonR3
				then
					close()
				end
			end)
		end)
	end
	CollectionService:GetInstanceAddedSignal("HoloScreen"):Connect(attach)
	for _, screen in CollectionService:GetTagged("HoloScreen") do
		attach(screen)
	end
end

return HoloFocus
