--!strict
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local Models = require(script.Parent.Parent.World.Models)
local RitualBase = require(script.Parent.RitualBase)
local B = Ctx.Balance.Ritual.Cat

local Cat = {}

function Cat.build(parent: Model)
	local m = Models.spawn(parent, "Cat", CFrame.new(5, 0, 5) * CFrame.Angles(0, math.pi, 0))
	local body = Models.mesh(m, "Cat_Body")
	StationBase.attach(body, {
		action = "쓰다듬기",
		hold = 1.5,
		nightOnly = true,
		onTrigger = function(p)
			if RitualBase.perform(p, "Cat", B.calm) then
				Cues.to(p, "Purr", body.Position)
			end
		end,
	})
end

return Cat
