--!strict
-- 정전: 전력이 35 이상 돌아올 때까지 어둠. 캐릭터에 손전등이 켜진다.
local Players = game:GetService("Players")
local Cues = require(script.Parent.Parent.Parent.Core.Cues)
local State = require(script.Parent.Parent.Parent.Needs.State)
local ShelterNeeds = require(script.Parent.Parent.Parent.Needs.ShelterNeeds)
local Vr = require(script.Parent.Parent.Parent.Xr.VrService)
local Util = require(script.Parent.Parent.Util)

local function setFlash(on: boolean)
	local list = if on then Util.participants() else Players:GetPlayers()
	for _, p in list do
		local r = Util.root(p)
		if r then
			local f = r:FindFirstChild("Flash")
			if on and not f then
				local l = Instance.new("PointLight")
				l.Name = "Flash"
				l.Range = 22
				l.Brightness = 1.4
				l.Color = Color3.fromHex("E6EEF2")
				l.Parent = r
			elseif not on and f then
				f:Destroy()
			end
		end
	end
end

return {
	name = "Blackout",
	run = function()
		Vr.ejectAll()
		State.set("Blackout", true)
		if ShelterNeeds.get("Power") > 12 then
			ShelterNeeds.add("Power", 12 - ShelterNeeds.get("Power"))
		end
		Cues.all("Blackout")
		local t = 0
		while t < 30 and State.get("RunActive") do
			setFlash(true)
			task.wait(0.5)
			t += 0.5
			if ShelterNeeds.get("Power") >= 35 then
				break
			end
		end
		State.set("Blackout", false)
		setFlash(false)
		if State.get("RunActive") then
			Cues.all("PowerBack")
		end
	end,
}
