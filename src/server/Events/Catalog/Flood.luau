--!strict
-- 침수: 벽 틈으로 물이 들어온다. 소리로 위치를 찾고(AR 렌즈 도움) 막는다.
-- 기계실이 잠기면 디젤 발전기가 멈춘다.
local CollectionService = game:GetService("CollectionService")
local Ctx = require(script.Parent.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Parent.Core.Cues)
local Energy = require(script.Parent.Parent.Parent.Needs.Energy)
local State = require(script.Parent.Parent.Parent.Needs.State)
local ShelterNeeds = require(script.Parent.Parent.Parent.Needs.ShelterNeeds)
local PlayerNeeds = require(script.Parent.Parent.Parent.Needs.PlayerNeeds)
local StationBase = require(script.Parent.Parent.Parent.Stations.StationBase)
local Build = require(script.Parent.Parent.Parent.World.Build)
local SoundLoops = require(script.Parent.Parent.Parent.World.SoundLoops)
local Layout = require(script.Parent.Parent.Parent.World.Layout)
local P = Ctx.Palette

local SPOTS: { { cf: CFrame, machine: boolean } } = {
	{ cf = Layout.at("Water", -11.6, 6, -4) * CFrame.Angles(0, math.rad(90), 0), machine = false },
	{ cf = Layout.at("Water", 11.4, 6, 4) * CFrame.Angles(0, math.rad(-90), 0), machine = false },
	{ cf = Layout.at("Water", -4, 7, 9.4), machine = false },
	{ cf = Layout.at("Water", 4, 7, 9.4), machine = false },
	{ cf = Layout.at("Water", -11.6, 4, 5) * CFrame.Angles(0, math.rad(90), 0), machine = false },
	{ cf = Layout.at("Machine", -11.6, 6, -5) * CFrame.Angles(0, math.rad(90), 0), machine = true },
	{ cf = Layout.at("Machine", -7, 8, 9.4), machine = true },
}

return {
	name = "Flood",
	run = function()
		local spot = SPOTS[math.random(#SPOTS)]
		local part = Build.part(
			workspace.Shelter,
			"Flood",
			Vector3.new(1.2, 1.2, 0.3),
			spot.cf,
			P.ConcreteDark,
			Enum.Material.Concrete
		)
		part:SetAttribute("ArKind", "Flood")
		CollectionService:AddTag(part, "ArTag")
		SoundLoops.add(part, "Drip")
		local drip = Instance.new("ParticleEmitter")
		drip.Rate = 9
		drip.Lifetime = NumberRange.new(0.8, 1)
		drip.Speed = NumberRange.new(0, 1)
		drip.Acceleration = Vector3.new(0, -30, 0)
		drip.Size = NumberSequence.new(0.25)
		drip.Color = ColorSequence.new(P.Fluorescent)
		drip.Transparency = NumberSequence.new(0.3)
		drip.EmissionDirection = Enum.NormalId.Bottom
		drip.Parent = part
		local patched = false
		local prompt = StationBase.attach(part, {
			action = "막기",
			hold = 2,
			onTrigger = function()
				patched = true
				Cues.all("Patch", part.Position)
			end,
		})
		ShelterNeeds.setExtraDrain("Water", 0.55 * PlayerNeeds.eventScale(), "Flood")
		if spot.machine then
			Energy.setFlooded(true)
		end
		local t = 0
		while not patched and t < 40 and State.get("RunActive") do
			task.wait(0.5)
			t += 0.5
		end
		ShelterNeeds.setExtraDrain("Water", 0, "Flood")
		if spot.machine then
			Energy.setFlooded(false)
		end
		if not patched and State.get("RunActive") then
			ShelterNeeds.add("Water", -10)
		end
		prompt:Destroy()
		part:Destroy()
	end,
}
