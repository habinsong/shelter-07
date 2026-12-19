--!strict
-- 폭풍: 환기구로 바람이 들어와 온기가 떨어진다. 환기구를 닫는다.
-- 태양광은 약해지고, 세운 풍력 터빈은 제동하지 않으면 고장 난다(PowerPlant).
local Ctx = require(script.Parent.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Parent.Core.Cues)
local State = require(script.Parent.Parent.Parent.Needs.State)
local Energy = require(script.Parent.Parent.Parent.Needs.Energy)
local ShelterNeeds = require(script.Parent.Parent.Parent.Needs.ShelterNeeds)
local PlayerNeeds = require(script.Parent.Parent.Parent.Needs.PlayerNeeds)
local StationBase = require(script.Parent.Parent.Parent.Stations.StationBase)
local Build = require(script.Parent.Parent.Parent.World.Build)
local SoundLoops = require(script.Parent.Parent.Parent.World.SoundLoops)
local P = Ctx.Palette

return {
	name = "Storm",
	run = function()
		local vent = Build.part(
			workspace.Shelter,
			"Vent",
			Vector3.new(3, 2.4, 0.5),
			CFrame.new(-8, 9.5, 13.5),
			P.Vent,
			Enum.Material.Metal
		)
		vent:SetAttribute("ArKind", "Storm")
		game:GetService("CollectionService"):AddTag(vent, "ArTag")
		SoundLoops.add(vent, "Wind")
		local dust = Instance.new("ParticleEmitter")
		dust.Rate = 14
		dust.Lifetime = NumberRange.new(1, 1.6)
		dust.Speed = NumberRange.new(10, 14)
		dust.EmissionDirection = Enum.NormalId.Front
		dust.Size = NumberSequence.new(0.2)
		dust.Color = ColorSequence.new(Color3.fromHex("7B8791"))
		dust.Transparency = NumberSequence.new(0.4)
		dust.Parent = vent
		local closed = false
		local prompt = StationBase.attach(vent, {
			action = "환기구 닫기",
			hold = 1.5,
			onTrigger = function()
				closed = true
				Cues.all("VentLatch", vent.Position)
			end,
		})
		ShelterNeeds.setExtraDrain("Warmth", 0.35 * PlayerNeeds.eventScale(), "Storm")
		Cues.all("Gust")
		Energy.setStorm(true)
		local t = 0
		while not closed and t < 25 and State.get("RunActive") do
			task.wait(0.5)
			t += 0.5
		end
		ShelterNeeds.setExtraDrain("Warmth", 0, "Storm")
		-- 환기구를 닫거나 제한 시간이 끝나면 즉시 소리와 입자, 프롬프트를 정리한다.
		dust.Enabled = false
		SoundLoops.remove(vent)
		prompt:Destroy()
		vent:Destroy()
		-- 바람은 환기구를 닫은 뒤에도 20초는 분다. 터빈을 멈출 시간이다.
		while t < 20 and State.get("RunActive") do
			task.wait(0.5)
			t += 0.5
		end
		Energy.setStorm(false)
	end,
}
