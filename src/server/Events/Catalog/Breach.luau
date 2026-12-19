--!strict
-- 균열: 기계실 쪽이나 주방 쪽 벽이 갈라져 수치가 샌다. 허브의 격벽을 내리면 새는 것이 멈추지만
-- 그쪽 방에는 12초 동안 갈 수 없다. 격벽은 시간이 지나면 저절로 올라온다.
local Ctx = require(script.Parent.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Parent.Core.Cues)
local ShelterNeeds = require(script.Parent.Parent.Parent.Needs.ShelterNeeds)
local PlayerNeeds = require(script.Parent.Parent.Parent.Needs.PlayerNeeds)
local State = require(script.Parent.Parent.Parent.Needs.State)
local Build = require(script.Parent.Parent.Parent.World.Build)
local Layout = require(script.Parent.Parent.Parent.World.Layout)
local SoundLoops = require(script.Parent.Parent.Parent.World.SoundLoops)
local Bulkhead = require(script.Parent.Parent.Parent.World.Bulkhead)
local P = Ctx.Palette

local MAX_LEAK = 26
local SEALED = 12

local SIDES = {
	West = { need = "Air", rate = 0.8, room = "Machine", at = Vector3.new(0, 4.5, -9.3) },
	East = { need = "Warmth", rate = 0.7, room = "Kitchen", at = Vector3.new(0, 4.5, -11.3) },
}
local ORDER = { "West", "East" }

return {
	name = "Breach",
	run = function()
		local side = ORDER[math.random(#ORDER)]
		local cfg = SIDES[side]
		local origin = Layout.at(cfg.room, cfg.at.X, cfg.at.Y, cfg.at.Z)
		local src =
			Build.part(workspace.Shelter, "BreachSource", Vector3.new(1, 1, 1), origin, P.Vent, Enum.Material.Metal, {
				Transparency = 1,
				CanCollide = false,
			})
		local steam = Instance.new("ParticleEmitter")
		steam.Rate = 22
		steam.Lifetime = NumberRange.new(1.2, 1.8)
		steam.Speed = NumberRange.new(8, 12)
		steam.EmissionDirection = Enum.NormalId.Front
		steam.Size = NumberSequence.new(0.5, 1.6)
		steam.Color = ColorSequence.new(P.Fluorescent)
		steam.Transparency = NumberSequence.new(0.35, 1)
		steam.Parent = src
		SoundLoops.add(src, "Wind")

		local sealed = false
		local stop = Bulkhead.Pulled:Connect(function(s: string)
			if s == side then
				sealed = true
			end
		end)
		State.set("Breach", side)
		ShelterNeeds.setExtraDrain(cfg.need, cfg.rate * PlayerNeeds.eventScale(), "Breach")
		Cues.all("Gust")

		local t = 0
		while not sealed and t < MAX_LEAK and State.get("RunActive") do
			task.wait(0.5)
			t += 0.5
		end
		stop()
		ShelterNeeds.setExtraDrain(cfg.need, 0, "Breach")
		State.set("Breach", "")
		steam.Enabled = false
		if sealed and State.get("RunActive") then
			Bulkhead.lower(side)
			local w = 0
			while w < SEALED and State.get("RunActive") do
				task.wait(0.5)
				w += 0.5
			end
			Bulkhead.raise(side)
		end
		task.wait(1.5)
		src:Destroy()
	end,
}
