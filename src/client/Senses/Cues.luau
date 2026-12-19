--!strict
-- 서버 Cue 이름을 감각 3채널(소리/촉각/시각)로 풀어 준다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Audio = require(script.Parent.Audio)
local Haptics = require(script.Parent.Haptics)
local Shake = require(script.Parent.Shake)
local Visual = require(script.Parent.Visual)

local Cues = {}

local function sfx(key: string, pos: Vector3?, vol: number?)
	if pos then
		Audio.playAt(key, pos, vol)
	else
		Audio.play2D(key, vol)
	end
end

local H: { [string]: (...any) -> () } = {
	Dawn = function()
		sfx("Dawn", nil, 0.5)
	end,
	CatAlert = function()
		Haptics.play("Tick")
		sfx("Meow", nil, 0.75)
	end,
	Lever = function(pos)
		Haptics.play("Tick")
		sfx("VentFan", pos, 0.75)
	end,
	Pump = function(pos)
		Haptics.play("Pulse")
		sfx("Pump", pos, 0.75)
	end,
	Crank = function(pos, coop)
		Haptics.play("Crank")
		Shake.add(if coop then 0.012 else 0.006, 0.6)
		sfx("Crank", pos)
	end,
	Fire = function(pos)
		Haptics.play("Tick")
		sfx("Fire", pos, 0.75)
	end,
	Sizzle = function(pos)
		Haptics.play("Hand")
		sfx("Sizzle", pos, 0.7)
	end,
	Pour = function(pos)
		Haptics.play("Hand")
		sfx("Kettle", pos, 0.28)
		task.delay(1.8, function()
			sfx("TeaPour", pos, 0.48)
		end)
	end,
	Bowl = function(pos)
		Haptics.play("Hand")
		sfx("Bowl", pos, 0.7)
	end,
	Grow = function(pos)
		Haptics.play("Pulse")
		sfx("Soil", pos, 0.45)
		sfx("Grow", pos, 0.55)
	end,
	Soil = function(pos)
		Haptics.play("Tick")
		sfx("Soil", pos, 0.7)
	end,
	Melody = function(pos)
		-- 마지막 네 음(라·솔·미·도)부터 재생해 끝음의 잔향을 살린다.
		Audio.playAt("MusicBox", pos, 0.8, false, 1.8)
		Haptics.play("Sway")
	end,
	Sway = function(pos)
		Haptics.play("Sway")
		Shake.add(0.01, 2.4, 3)
		sfx("Hammock", pos, 0.65)
	end,
	Purr = function(pos)
		Haptics.play("Purr")
		sfx("Purr", pos)
	end,
	Lock = function(pos)
		Haptics.play("Pulse")
		sfx("Radio", pos)
	end,
	RadioShift = function()
		sfx("Static", nil, 0.5)
	end,
	Click = function(pos)
		Haptics.play("Tick")
		sfx("Click", pos)
	end,
	ArScan = function(pos)
		Haptics.play("Tick")
		sfx("ArScan", pos, 0.6)
	end,
	VentLatch = function(pos)
		Haptics.play("Tick")
		sfx("VentLatch", pos, 0.65)
	end,
	Brake = function(pos)
		Haptics.play("Tick")
		sfx("Brake", pos, 0.52)
	end,
	Ignition = function(pos)
		sfx("Ignition", pos, 0.42)
	end,
	CoastDown = function(pos)
		sfx("CoastDown", pos, 0.5)
	end,
	Fracture = function(pos)
		Shake.add(0.004, 0.45, 19)
		sfx("Fracture", pos, 0.8)
	end,
	Collapse = function(pos)
		sfx("Collapse", pos, 0.75)
	end,
	Patch = function(pos)
		Haptics.play("Tick")
		sfx("Repair", pos, 0.75)
	end,
	Bulkhead = function(pos)
		Haptics.play("Hit")
		Shake.add(0.015, 0.45, 22)
		sfx("Bulkhead", pos, 0.85)
	end,
	Revive = function(pos)
		Haptics.play("Pulse")
		sfx("Revive", pos, 0.75)
	end,
	RumbleLow = function(seconds)
		Haptics.play("RumbleLow", seconds)
		Shake.add(0.003, seconds, 40)
		sfx("Rumble", nil, 0.5)
		Visual.tableHint(seconds + 4)
	end,
	Heat = function(seconds)
		Haptics.play("RumbleLow", math.min(seconds, 4))
		Visual.heat(seconds)
		sfx("HeatWave", nil, 0.55)
	end,
	Rumble = function(_, seconds)
		Haptics.play("Rumble", seconds)
		Shake.add(0.03, seconds, 22)
		Visual.dust(seconds)
		sfx("Rumble", nil, 1)
	end,
	Hit = function()
		Haptics.play("Hit")
		Shake.add(0.05, 0.5, 25)
		sfx("Impact", nil, 0.85)
	end,
	Blackout = function()
		Haptics.play("Hit")
		Shake.add(0.01, 0.4, 20)
		sfx("PowerDown", nil, 0.8)
	end,
	PowerBack = function()
		Haptics.play("Tick")
		sfx("PowerUp", nil, 0.75)
	end,
	Gust = function()
		Shake.add(0.004, 3, 12)
		sfx("Wind", nil, 0.6)
	end,
	Night = function()
		sfx("Night", nil, 0.4)
	end,
}

function Cues.start()
	Remotes.get("Cue").OnClientEvent:Connect(function(name: string, ...)
		local fn = H[name]
		if fn then
			fn(...)
		end
	end)
end

return Cues
