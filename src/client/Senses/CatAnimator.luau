--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CatMotion = require(ReplicatedStorage.Shared.Util.CatMotion)

local CatAnimator = {}
local STRIDE = 2.05
local TAIL_BASE = CFrame.new(0.93, 0.32, 0.1)

-- 원본은 접은 발까지 몸통에 합쳐져 있다. 다리를 펴는 동안에만 관절을 보여 준다.
local function limb(body: BasePart, name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Color = body.Color
	part.Material = body.Material
	part.Transparency = 1
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	part.Parent = body
	return part
end

local function segment(part: Part, a: Vector3, b: Vector3, width: number)
	part.Size = Vector3.new(width, width, (b - a).Magnitude + width * 0.65)
	part.CFrame = CFrame.lookAt((a + b) / 2, b)
end

local function leg(body: BasePart, front: boolean, side: number)
	local upper = limb(body, if front then "Shoulder" else "Haunch")
	local lower = limb(body, if front then "Foreleg" else "Hock")
	local paw = limb(body, "Paw")
	paw.Size = Vector3.new(0.36, 0.22, 0.27)
	local phase = (if side < 0 then 0.5 else 0) + (if front then 0 else 0.2)
	local hip = Vector3.new(if front then -0.94 else 0.55, 0.46, side * (if front then 0.24 else 0.42))

	return function(ground: CFrame, torso: CFrame, stand: number, cycle: number, weight: number)
		local hidden = if stand < 0.08 then 1 else 0
		upper.Transparency, lower.Transparency, paw.Transparency = hidden, hidden, hidden
		if hidden == 1 then
			return
		end
		-- 지지기에는 몸이 전진한 거리만큼 발을 뒤로 보내 바닥에 고정한다.
		local step = (cycle + phase) % 1
		local swing = math.max(0, (step - 0.6) / 0.4)
		local reach = (step - 0.3 - swing * swing * (3 - 2 * swing)) * STRIDE * weight
		local lift = math.sin(math.pi * swing) ^ 2 * weight
		local foot = Vector3.new((if front then -1.1 else 0.54) + reach, 0.112 + 0.23 * lift, hip.Z)
		local ankle = ground:PointToWorldSpace(foot + Vector3.new(0.06, 0.04, 0))
		local joint = torso:PointToWorldSpace(hip)
		-- 앞다리는 접힌 원본 발을 감싸고, 뒷다리의 발목은 뒤로 굽힌다.
		local knee = if front
			then torso:PointToWorldSpace(Vector3.new(-1.09 + 0.1 * reach, -0.08 * stand + 0.08 * lift, hip.Z))
			else joint:Lerp(ankle, 0.54) + ground.RightVector * 0.24 * (stand + lift * 0.5)
		segment(upper, joint, knee, if front then 0.43 else 0.45)
		segment(lower, knee, ankle, 0.23)
		paw.CFrame = ground * CFrame.new(foot) * CFrame.Angles(0, 0, 0.3 * lift)
	end
end

local function bind(cat: Model)
	local body = cat:WaitForChild("Cat_Body") :: MeshPart
	local legs = { leg(body, true, -1), leg(body, true, 1), leg(body, false, -1), leg(body, false, 1) }
	local rested: number? = nil
	local connection = RunService.PreRender:Connect(function()
		local start = cat:GetAttribute("WalkStart")
		if not start or start == rested then
			return
		end
		local ground, stand, distance, weight, done = CatMotion.sample(cat, workspace:GetServerTimeNow())
		local cycle = distance / STRIDE
		local phase = cycle * math.pi * 2
		local sway = math.sin(phase) * weight
		local bob = math.sin(2 * phase) * weight
		local torso = ground
			* CFrame.new(0, 0.65 * stand + 0.036 * bob, 0.045 * sway)
			* CFrame.Angles(0.045 * sway, 0.035 * sway, 0.028 * bob + 0.09 * stand * (1 - stand))
		for _, part in cat:GetChildren() do
			if not part:IsA("MeshPart") then
				continue
			end
			local pose: CFrame = part:GetAttribute("RestPose")
			if part.Name == "Cat_Tail" and not done then
				local wave = math.sin(phase - 0.8) * weight
				pose = TAIL_BASE
					* CFrame.Angles(-1.28 * stand + 0.12 * wave, 0, 0.18 * sway)
					* TAIL_BASE:Inverse()
					* pose
			elseif part.Name == "Cat_Ears" then
				pose *= CFrame.Angles(0, 0, 0.08 * math.sin(phase * 2 - 0.6) * weight)
			end
			part.CFrame = torso * pose
		end
		for _, animate in legs do
			animate(ground, torso, stand, cycle, weight)
		end
		if done then
			rested = start
		end
	end)
	cat.Destroying:Once(function()
		connection:Disconnect()
	end)
end

function CatAnimator.start()
	local function add(inst: Instance)
		if inst:IsA("Model") then
			bind(inst)
		end
	end
	CollectionService:GetInstanceAddedSignal("RoamingCat"):Connect(add)
	for _, cat in CollectionService:GetTagged("RoamingCat") do
		add(cat)
	end
end

return CatAnimator
