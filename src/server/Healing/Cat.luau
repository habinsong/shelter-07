--!strict
local RunService = game:GetService("RunService")
local Ctx = require(script.Parent.Parent.Core.Context)
local CatMotion = require(Ctx.Shared.Util.CatMotion)
local Cues = require(script.Parent.Parent.Core.Cues)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local Models = require(script.Parent.Parent.World.Models)
local RitualBase = require(script.Parent.RitualBase)
local B = Ctx.Balance.Ritual.Cat

local Cat = {}
local rng = Random.new()

-- 거주실 벽 쪽 가구 안쪽에서 출발점과 같은 쪽 통로를 고른다.
-- 두 점이 탁자의 같은 변 바깥에 있으면 중간에 방향을 바꿔도 탁자를 가로지르지 않는다.
local function destination(from: Vector3): Vector3?
	for _ = 1, 24 do
		local target = Vector3.new(rng:NextNumber(-15, 15), 0, rng:NextNumber(-9, 8))
		local distance = (target - from).Magnitude
		if
			distance >= 5
			and distance <= 18
			and (
				math.min(from.Z, target.Z) >= 2.7
				or math.max(from.Z, target.Z) <= -6.7
				or math.min(from.X, target.X) >= 6.7
				or math.max(from.X, target.X) <= -6.7
			)
		then
			return target
		end
	end
	return nil
end

local function wander(cat: Model, body: MeshPart, prompt: ProximityPrompt)
	local pivot = cat:GetPivot()
	for _, part in cat:GetChildren() do
		if part:IsA("BasePart") then
			part:SetAttribute("RestPose", pivot:ToObjectSpace(part.CFrame))
		end
	end
	cat:AddTag("RoamingCat")
	local moving = false
	local nextWalk = workspace:GetServerTimeNow() + rng:NextNumber(1.5, 3.5)
	prompt.PromptButtonHoldBegan:Connect(function(player)
		local root = player.Character and player.Character.PrimaryPart
		if
			not prompt.Enabled
			or not root
			or (root.Position - body.Position).Magnitude > prompt.MaxActivationDistance + 1
		then
			return
		end
		local now = workspace:GetServerTimeNow()
		nextWalk = math.max(nextWalk, now + prompt.HoldDuration + 1)
		if moving and not cat:GetAttribute("WalkStop") then
			cat:SetAttribute("WalkStop", now - cat:GetAttribute("WalkStart"))
		end
	end)

	while cat.Parent do
		local now = workspace:GetServerTimeNow()
		if not moving and now >= nextWalk then
			local from = cat:GetPivot()
			local goal = destination(from.Position)
			if not goal then
				task.wait(0.25)
				continue
			end
			cat:SetAttribute("WalkFrom", from)
			cat:SetAttribute("WalkTo", goal)
			cat:SetAttribute("WalkSpeed", rng:NextNumber(2.4, 3.8))
			cat:SetAttribute("WalkStop", nil)
			cat:SetAttribute("WalkStart", now)
			moving = true
		end
		if moving then
			local ground, stand, _, _, done = CatMotion.sample(cat, now)
			cat:PivotTo(ground + Vector3.yAxis * (stand * 0.65))
			if done then
				moving = false
				nextWalk = math.max(nextWalk, now + rng:NextNumber(3, 8))
			end
		end
		task.wait(if moving then 1 / 12 else 0.25)
	end
end

function Cat.build(parent: Model)
	local m = Models.spawn(parent, "Cat", CFrame.new(5, 0, 5) * CFrame.Angles(0, math.pi, 0))
	local body = Models.mesh(m, "Cat_Body")
	local prompt = StationBase.attach(body, {
		action = "쓰다듬기",
		hold = 1.5,
		nightOnly = true,
		onTrigger = function(p)
			if RitualBase.perform(p, "Cat", B.calm) then
				Cues.to(p, "Purr", body.Position)
			end
		end,
	})
	if RunService:IsRunning() then
		task.spawn(wander, m, body, prompt)
	end
end

return Cat
