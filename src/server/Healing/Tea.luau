--!strict
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local ShelterNeeds = require(script.Parent.Parent.Needs.ShelterNeeds)
local Specialty = require(script.Parent.Parent.Team.Specialty)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local Build = require(script.Parent.Parent.World.Build)
local Models = require(script.Parent.Parent.World.Models)
local RitualBase = require(script.Parent.RitualBase)
local B, P = Ctx.Balance.Ritual.Tea, Ctx.Palette

local Tea = {}

function Tea.build(parent: Model)
	local m = Build.model(parent, "TeaCorner")
	local turn = CFrame.Angles(0, math.pi, 0)
	Models.spawn(m, "TeaCounter", CFrame.new(10, 0, -12.9) * turn)
	Models.hitbox(parent.Collision, "TeaCounterHit", Vector3.new(4.5, 3, 2.2), CFrame.new(10, 1.5, -12.9))
	local set = Models.spawn(m, "TeaSet", CFrame.new(10, 3, -12.9) * turn)
	set:ScaleTo(0.65) -- 카운터 깊이(2.2)에 맞춰 벽을 파고들지 않게
	local kettle = Models.mesh(set, "TeaSet_KettleSteel")
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Enabled = false
	steam.Lifetime = NumberRange.new(1.2, 2)
	steam.Speed = NumberRange.new(1, 2)
	steam.EmissionDirection = Enum.NormalId.Top
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.2) })
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
	steam.Color = ColorSequence.new(P.Fluorescent)
	steam.Parent = kettle
	local prompt = StationBase.attach(kettle, {
		action = "차 끓이기",
		hold = 3,
		nightOnly = true,
		onTrigger = function(p)
			local mult = RitualBase.perform(p, "Tea", B.calm, Specialty.bonus(p, "Care", 0.15))
			if mult then
				ShelterNeeds.add("Warmth", B.warmth)
				steam:Emit(14)
				Cues.all("Pour", kettle.Position)
			end
		end,
	})
	prompt:AddTag("Ritual_Tea")
end

return Tea
