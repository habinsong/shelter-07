--!strict
-- 램프 밝기와 실내 조명 톤. 위상, 전력, 정전 여부로 정한다.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Ctx = require(script.Parent.Parent.Core.Context)
local State = require(script.Parent.Parent.Needs.State)
local P = Ctx.Palette

local LampRig = {}

local TONES = {
	Lobby = { color = P.Fluorescent, level = 1.0 },
	Dawn = { color = Color3.fromHex("9FB8C8"), level = 0.8 },
	Day = { color = P.Fluorescent, level = 1.0 },
	Dusk = { color = Color3.fromHex("E8B676"), level = 0.85 },
	Night = { color = Color3.fromHex("E2A458"), level = 0.6 },
}

function LampRig.isDark(): boolean
	return State.get("Blackout") == true or (State.get("Power") or 0) <= 0
end

function LampRig.update()
	local tone = TONES[State.get("Phase") or "Lobby"] or TONES.Lobby
	local power: number = State.get("Power") or 0
	local level = tone.level * math.clamp(power / 40, 0.15, 1)
	if State.get("Blackout") then
		level = 0.03
	end
	-- 전력이 낮으면 깜빡임
	if power < 20 and not State.get("Blackout") then
		level *= if math.random() < 0.15 then 0.2 else 1
	end
	for _, lamp in CollectionService:GetTagged("Lamp") do
		local light = lamp:FindFirstChildOfClass("PointLight")
		if light then
			light.Brightness = 1.0 * level
			light.Color = tone.color
		end
		(lamp :: Part).Color = tone.color:Lerp(P.Rubber, 1 - math.clamp(level, 0, 1))
	end
	Lighting.Ambient = tone.color:Lerp(Color3.new(0, 0, 0), 0.82 - 0.1 * level)
	Lighting.OutdoorAmbient = Lighting.Ambient
	Lighting.Brightness = 0
	Lighting.ClockTime = 0
	Lighting.ExposureCompensation = -0.2 + 0.5 * level
end

return LampRig
