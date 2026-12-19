--!strict
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local PlayerNeeds = require(script.Parent.Parent.Needs.PlayerNeeds)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local Models = require(script.Parent.Parent.World.Models)
local RitualBase = require(script.Parent.RitualBase)
local B = Ctx.Balance.Ritual.Hammock

local Hammock = {}

function Hammock.build(parent: Model)
	local m = Models.spawn(parent, "Hammock", CFrame.new(9, 0, 12))
	local cloth = Models.mesh(m, "Hammock_Cloth")
	StationBase.attach(cloth, {
		action = "눕기",
		hold = 3,
		cooldown = 12,
		onTrigger = function(p)
			PlayerNeeds.addHealth(p, B.health)
			RitualBase.perform(p, "Hammock", B.calm)
			Cues.to(p, "Sway", cloth.Position)
		end,
	})
end

return Hammock
