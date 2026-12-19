--!strict
-- 기절한 팀원을 일으키는 프롬프트. 기절 중인 캐릭터에만 켜진다.
local Players = game:GetService("Players")
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local PlayerNeeds = require(script.Parent.Parent.Needs.PlayerNeeds)
local Specialty = require(script.Parent.Specialty)

local Downed = {}

local function attach(p: Player, char: Model)
	local root = char:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	if not root then
		return
	end
	char:WaitForChild("Humanoid", 5)
	PlayerNeeds.reapply(p)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "일으키기"
	prompt.HoldDuration = 2
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(helper)
		if
			helper ~= p
			and helper:GetAttribute("InRun")
			and not helper:GetAttribute("Downed")
			and p:GetAttribute("Downed")
		then
			PlayerNeeds.revive(p)
			if helper:GetAttribute("Specialty") == "Care" then
				PlayerNeeds.addHealth(p, 15)
				PlayerNeeds.addCalm(p, 10)
			end
			Cues.all("Revive", root.Position)
		end
	end)
	task.spawn(function()
		while prompt.Parent do
			prompt.Enabled = p:GetAttribute("Downed") == true
			local hasCare = false
			for _, q in PlayerNeeds.participants() do
				if q ~= p and not q:GetAttribute("Downed") and q:GetAttribute("Specialty") == "Care" then
					hasCare = true
					break
				end
			end
			prompt.HoldDuration = if hasCare then 2 / 1.25 else 2
			task.wait(0.4)
		end
	end)
end

function Downed.start()
	local function hook(p: Player)
		p.CharacterAdded:Connect(function(c)
			attach(p, c)
		end)
		if p.Character then
			task.spawn(attach, p, p.Character)
		end
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
end

return Downed
