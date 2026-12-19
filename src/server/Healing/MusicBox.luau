--!strict
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local State = require(script.Parent.Parent.Needs.State)
local PlayerNeeds = require(script.Parent.Parent.Needs.PlayerNeeds)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local Build = require(script.Parent.Parent.World.Build)
local Models = require(script.Parent.Parent.World.Models)
local RitualBase = require(script.Parent.RitualBase)
local B = Ctx.Balance.Ritual.Music

local MusicBox = {}
local lastDay = 0

function MusicBox.build(parent: Model)
	local m = Build.model(parent, "MusicBox")
	local shelf = CFrame.new(-16.2, 0, 12.95)
	Models.spawn(m, "MusicShelf", shelf)
	Models.hitbox(parent.Collision, "MusicShelfHit", Vector3.new(3.4, 2.6, 2), shelf * CFrame.new(0, 1.3, 0))
	local box = Models.mesh(Models.spawn(m, "MusicBox", shelf * CFrame.new(0, 2.6, 0)), "MusicBox_Wood")
	local prompt = StationBase.attach(box, {
		action = "태엽 감기",
		hold = 2,
		nightOnly = true,
		onTrigger = function(p)
			if RitualBase.perform(p, "Music", B.calm) then
				Cues.all("Melody", box.Position)
				local day: number = State.get("Day") or 0
				if lastDay ~= day then
					lastDay = day
					for _, q in PlayerNeeds.participants() do
						if q ~= p then
							PlayerNeeds.addCalm(q, B.others)
						end
					end
				end
			end
		end,
	})
	prompt:AddTag("Ritual_Music")
	prompt.UIOffset = Vector2.new(0, 42)
end

function MusicBox.reset()
	lastDay = 0
end

return MusicBox
