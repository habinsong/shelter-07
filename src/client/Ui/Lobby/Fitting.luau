--!strict
local Wear = require(game:GetService("ReplicatedStorage").Shared.Util.Wear)
local Fitting = {}
type Values = { [string]: number }
local frames: { [string]: { number } } = {
	Full = { 0.41, 5.79 },
	Head = { 2.39, 1.97 },
	Face = { 2.18, 1.53 },
	Chest = { 0.9, 2.73 },
	Hip = { -0.88, 2.69 },
}

function Fitting.view(parent: GuiObject, section: string?, angle: number)
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Fitting"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(178, 187, 202)
	viewport.LightColor = Color3.fromRGB(255, 240, 219)
	viewport.LightDirection = Vector3.new(0.48, -0.85, 0.74)
	viewport.Parent = parent
	local camera = Instance.new("Camera")
	camera.FieldOfView = 19
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local model = Instance.new("Model")
	model.Name = "Outfit"
	model.Parent = viewport
	local function aim(yaw: number, mode: string)
		local crop = frames[mode]
		local target = Vector3.new(0, crop[1], 0)
		local distance = crop[2] / (2 * math.tan(math.rad(camera.FieldOfView * 0.5)))
		camera.CFrame = CFrame.lookAt(target + Vector3.new(math.sin(yaw), 0.074, -math.cos(yaw)) * distance, target)
	end
	aim(angle, section or "Full")
	local function show(values: Values): boolean
		return Wear.dress(model, values, nil, section)
	end
	return { viewport = viewport, aim = aim, show = show }
end
return Fitting
