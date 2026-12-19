--!strict
-- 폭염: 전조 4초 뒤 12초 동안 은신처가 달아오른다. 냉방으로 전력과 물이 더 빠지고,
-- 하수처리실(펌프가 도는 서남쪽 방) 밖에 있으면 몸이 상한다.
local Cues = require(script.Parent.Parent.Parent.Core.Cues)
local State = require(script.Parent.Parent.Parent.Needs.State)
local ShelterNeeds = require(script.Parent.Parent.Parent.Needs.ShelterNeeds)
local PlayerNeeds = require(script.Parent.Parent.Parent.Needs.PlayerNeeds)
local Layout = require(script.Parent.Parent.Parent.World.Layout)
local Vr = require(script.Parent.Parent.Parent.Xr.VrService)
local Util = require(script.Parent.Parent.Util)

local HEAT_SECONDS = 12

local function inCoolRoom(p: Player): boolean
	local r = Util.root(p)
	local room = Layout.rooms.Water
	if not r then
		return false
	end
	local d = r.Position - room.center
	return math.abs(d.X) <= room.hx and math.abs(d.Z) <= room.hz
end

return {
	name = "Heat",
	run = function()
		Vr.ejectAll()
		Cues.all("CatAlert")
		Cues.all("Heat", 4 + HEAT_SECONDS)
		task.wait(4)
		if not State.get("RunActive") then
			return
		end
		State.set("Heat", true)
		local scale = PlayerNeeds.eventScale()
		ShelterNeeds.setExtraDrain("Power", 0.4 * scale, "Heat")
		ShelterNeeds.setExtraDrain("Water", 0.15 * scale, "Heat")
		for _ = 1, HEAT_SECONDS do
			if not State.get("RunActive") then
				break
			end
			task.wait(1)
			if not State.get("RunActive") then
				break
			end
			for _, p in Util.participants() do
				if inCoolRoom(p) then
					PlayerNeeds.addCalm(p, 0.3)
				else
					PlayerNeeds.addHealth(p, -1.2 * scale)
					PlayerNeeds.addCalm(p, -0.5 * scale)
				end
			end
		end
		State.set("Heat", false)
		ShelterNeeds.setExtraDrain("Power", 0, "Heat")
		ShelterNeeds.setExtraDrain("Water", 0, "Heat")
	end,
}
