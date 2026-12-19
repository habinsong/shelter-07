--!strict
-- 화분: 하루에 한 번 돌보면 한 단계 자란다. 최종 단계는 정원 엔딩 조건.
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local State = require(script.Parent.Parent.Needs.State)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local Models = require(script.Parent.Parent.World.Models)
local RitualBase = require(script.Parent.RitualBase)
local B = Ctx.Balance.Ritual.Plant

local Plant = {}
local tree: Model
local lastGrown = 0
local POS = Vector3.new(4.5, 0, 11.6)

local function render()
	local growth = math.clamp((State.get("PlantStage") or 0) / Ctx.Balance.PlantStages, 0, 1)
	tree:ScaleTo(0.13 + 0.04 * growth)
end

function Plant.build(parent: Model)
	local model = Models.spawn(parent, "Plant", CFrame.new(POS))
	for _, part in model:GetChildren() do
		if part:IsA("MeshPart") and part.Name:match("^Plant%d_") then
			part:Destroy()
		end
	end
	local soil = Models.mesh(model, "Plant_Soil")
	tree = Models.spawn(model, "TreeBroad", soil.CFrame * CFrame.new(0, soil.Size.Y / 2 - 0.04, 0))
	Models.hitbox(parent.Collision, "PlantHit", Vector3.new(2.2, 1.4, 2.2), CFrame.new(POS + Vector3.new(0, 0.7, 0)))
	local pot = Models.mesh(model, "Plant_Pot")
	State.set("PlantStage", 0)
	render()
	StationBase.attach(pot, {
		action = "화분 돌보기",
		hold = 2,
		nightOnly = true,
		onTrigger = function(p)
			if RitualBase.perform(p, "Plant", B.calm) then
				local day: number = State.get("Day") or 0
				if lastGrown ~= day and (State.get("PlantStage") or 0) < Ctx.Balance.PlantStages then
					lastGrown = day
					State.set("PlantStage", (State.get("PlantStage") or 0) + 1)
					render()
					Cues.all("Grow", pot.Position)
				else
					Cues.all("Soil", pot.Position)
				end
			end
		end,
	})
end

function Plant.reset()
	lastGrown = 0
	State.set("PlantStage", 0)
	render()
end

return Plant
