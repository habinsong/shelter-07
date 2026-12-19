--!strict
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local ShelterNeeds = require(script.Parent.Parent.Needs.ShelterNeeds)
local Specialty = require(script.Parent.Parent.Team.Specialty)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local Models = require(script.Parent.Parent.World.Models)
local RitualBase = require(script.Parent.RitualBase)
local B = Ctx.Balance.Ritual.Meal

local Meal = {}

-- 중앙 탁자 위에 그릇을 놓고 함께 먹는다.
function Meal.build(parent: Model)
	local tableTop = Models.mesh(parent:FindFirstChild("Table") :: Model, "Table_Top")
	for i, pos in { { -3.9, -2.6 }, { -3.9, -1.4 }, { 3.9, -2.6 }, { 3.9, -1.4 } } do
		Models.spawn(parent, "Bowl", CFrame.new(pos[1], 3.75, pos[2]), { name = "Bowl" .. i })
	end
	local prompt = StationBase.attach(tableTop, {
		action = "함께 먹기",
		hold = 2,
		nightOnly = true,
		enabled = function()
			return ShelterNeeds.get("Food") >= -B.food
		end,
		onTrigger = function(p)
			local mult = RitualBase.perform(p, "Meal", B.calm, Specialty.bonus(p, "Cook", 0.15))
			if mult then
				ShelterNeeds.add("Food", B.food)
				Cues.all("Bowl", tableTop.Position)
			end
		end,
	})
	prompt:AddTag("Ritual_Meal")
end

return Meal
