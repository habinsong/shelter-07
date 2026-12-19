--!strict
-- 서버가 표시한 공간음과 각 플레이어만 듣는 호흡·심박.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Audio = require(script.Parent.Audio)

local Soundscape = {}
local levels: { [string]: number } = {
	LampHum = 0.048,
	Duct = 0.14,
	Clockwork = 0.23,
	Hearth = 0.29,
	Drip = 0.54,
	Inrush = 0.28,
	PressureLeak = 0.32,
	Wind = 0.38,
	Static = 0.27,
	DieselLoop = 0.32,
	TurbineLoop = 0.29,
}

local function bindRooms(state: Instance)
	local handles: { [Instance]: { Instance } } = {}
	local function sync(h: Instance)
		local p = h:FindFirstChildOfClass("AudioPlayer")
		if not p then
			return
		end
		local key = h.Name
		local gain = levels[key] or 0.5
		if key == "LampHum" or key == "Duct" then
			if state:GetAttribute("Blackout") or (state:GetAttribute("Power") or 0) <= 0 then
				gain = 0
			end
		elseif key == "Hearth" then
			gain *= 0.45 + 0.55 * (state:GetAttribute("Warmth") or 0) / 100
		elseif key == "Clockwork" or key == "TurbineLoop" then
			if not state:GetAttribute("RunActive") then
				gain = 0
			elseif key == "TurbineLoop" then
				p.PlaybackSpeed = if state:GetAttribute("Storm")
					then 1.48
					else 0.8 + 0.32 * (state:GetAttribute("Wind") or 0.65)
			end
		end
		Audio.setVolume(p, gain)
	end

	local function add(inst: Instance)
		if handles[inst] or not inst:IsA("BasePart") then
			return
		end
		local key = inst:GetAttribute("Sound")
		if typeof(key) ~= "string" then
			return
		end
		local group = {}
		handles[inst] = group
		for _, name in if key == "Drip" then { "Drip", "Inrush" } else { key } do
			local h = Audio.playAt(name, inst, 0, true)
			if h then
				table.insert(group, h)
				sync(h)
			end
		end
	end

	CollectionService:GetInstanceAddedSignal("SoundLoop"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("SoundLoop"):Connect(function(inst)
		for _, h in handles[inst] or {} do
			h:Destroy()
		end
		handles[inst] = nil
	end)
	for _, inst in CollectionService:GetTagged("SoundLoop") do
		add(inst)
	end
	for _, attr in { "Blackout", "Power", "Warmth", "RunActive", "Storm", "Wind" } do
		state:GetAttributeChangedSignal(attr):Connect(function()
			for _, group in handles do
				for _, h in group do
					sync(h)
				end
			end
		end)
	end
end

local function bindVitals(me: Player)
	local active: { [string]: Instance } = {}
	local function layer(key: string, amount: number, gain: number, speed: number)
		local h = active[key]
		if amount <= 0 then
			if h then
				h:Destroy()
				active[key] = nil
			end
			return
		end
		if not h then
			h = Audio.play2D(key, 0, true)
			active[key] = h
		end
		local p = h and h:FindFirstChildOfClass("AudioPlayer")
		if p then
			Audio.setVolume(p, gain * amount)
			p.PlaybackSpeed = speed
		end
	end

	local function sync()
		local playing = me:GetAttribute("InRun") and not me:GetAttribute("Downed")
		local health = if playing then me:GetAttribute("Health") or 100 else 100
		local calm = if playing then me:GetAttribute("Calm") or 70 else 70
		local stress = math.clamp(1 - calm / 35, 0, 1)
		local hurt = math.clamp(1 - health / 45, 0, 1)
		local pulse = math.max(stress * 0.65, hurt)
		layer("Pulse", pulse, 0.32, 1 + 0.45 * pulse)
		layer("Breath", math.max(stress, hurt * 0.65), 0.16, 1 + 0.24 * stress)
	end
	for _, attr in { "InRun", "Downed", "Health", "Calm" } do
		me:GetAttributeChangedSignal(attr):Connect(sync)
	end
	sync()
end

function Soundscape.start()
	bindVitals(Players.LocalPlayer)
	bindRooms(ReplicatedStorage:WaitForChild("ShelterState"))
end

return Soundscape
