--!strict
-- 의식 공통: 하루 1회, 동참 인원에 따른 배수.
local Players = game:GetService("Players")
local Ctx = require(script.Parent.Parent.Core.Context)
local State = require(script.Parent.Parent.Needs.State)
local PlayerNeeds = require(script.Parent.Parent.Needs.PlayerNeeds)
local Balance = Ctx.Balance

local RitualBase = {}
local recent: { [string]: { [Player]: number } } = {}

-- 평온을 올리고 적용된 배수를 돌려준다. 오늘 이미 했으면 nil.
function RitualBase.perform(player: Player, key: string, baseCalm: number, bonus: number?): number?
	local day = State.get("Day") or 0
	local attr = "Ritual_" .. key
	if player:GetAttribute(attr) == day then
		return nil
	end
	player:SetAttribute(attr, day)
	local now = os.clock()
	recent[key] = recent[key] or {}
	recent[key][player] = now
	local count = 0
	for _, t in recent[key] do
		if now - t < Balance.RitualJoinWindow then
			count += 1
		end
	end
	local mult = (Balance.RitualMult[math.clamp(count, 1, 4)] or 1.5) * (bonus or 1)
	PlayerNeeds.addCalm(player, baseCalm * mult)
	player:SetAttribute("RitualDone", (player:GetAttribute("RitualDone") or 0) + 1)
	return mult
end

local RITUAL_KEYS = { "Tea", "Meal", "Plant", "Music", "Hammock", "Cat", "Vr" }

function RitualBase.reset()
	recent = {}
	for _, p in Players:GetPlayers() do
		p:SetAttribute("RitualDone", 0)
		for _, k in RITUAL_KEYS do
			p:SetAttribute("Ritual_" .. k, nil)
		end
	end
end

return RitualBase
