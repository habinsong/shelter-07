--!strict
local Players = game:GetService("Players")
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
	Models.spawn(m, "MusicShelf", CFrame.new(-14, 0, 12.95))
	Models.hitbox(parent.Collision, "MusicShelfHit", Vector3.new(3.4, 2.6, 2), CFrame.new(-14, 1.3, 12.95))
	local box = Models.mesh(Models.spawn(m, "MusicBox", CFrame.new(-14, 2.6, 12.95)), "MusicBox_Wood")
	StationBase.attach(box, {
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
end

function MusicBox.reset()
	lastDay = 0
end

return MusicBox
