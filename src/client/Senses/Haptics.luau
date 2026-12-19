--!strict
-- 햅틱 단일 진입점. HapticEffect -> HapticService -> 없음 순으로 폴백한다.
-- 게임 코드는 의미 이름만 부른다(PRD 03-immersion/haptic-design.md).
local Debris = game:GetService("Debris")
local HapticService = game:GetService("HapticService")
local Settings = require(script.Parent.Settings)

local Haptics = {}

type Keys = { { number } } -- { 시간(ms), 값(0~1) }

local function gen(ms: number, step: number, fn: (number) -> number): Keys
	local keys = { { 0, 0 } }
	for t = step, ms, step do
		table.insert(keys, { t, math.clamp(fn(t), 0, 1) })
	end
	table.insert(keys, { ms + step, 0 })
	return keys
end

local PRESETS: { [string]: Keys? } = {
	Pulse = { { 0, 0 }, { 50, 0.8 }, { 110, 0.15 }, { 190, 0.55 }, { 300, 0 } },
	Hand = { { 0, 0 }, { 120, 0.35 }, { 400, 0.2 }, { 600, 0 } },
	Crank = { { 0, 0 }, { 80, 0.5 }, { 300, 0.35 }, { 500, 0.5 }, { 700, 0 } },
	Hit = { { 0, 0 }, { 30, 1 }, { 250, 0.2 }, { 450, 0 } },
	Sway = gen(1600, 100, function(t)
		return 0.15 + 0.12 * math.sin(t / 250)
	end),
	Purr = gen(1200, 40, function(t)
		return if (t // 40) % 2 == 0 then 0.08 else 0.22
	end),
}

local function noise(ms: number, lo: number, hi: number): Keys
	return gen(ms, 80, function(t)
		return lo + (hi - lo) * (math.noise(t / 90, 3.1) * 0.5 + 0.5)
	end)
end

local function viaEffect(name: string, keys: Keys?, uiClick: boolean): boolean
	return pcall(function()
		local e = Instance.new("HapticEffect")
		if uiClick then
			e.Type = Enum.HapticEffectType.UIClick
		else
			e.Type = Enum.HapticEffectType.Custom
			local out = {}
			for _, k in keys :: Keys do
				table.insert(
					out,
					FloatCurveKey.new(
						k[1],
						math.clamp(k[2] * Settings.intensity, 0, 1),
						Enum.KeyInterpolationMode.Linear
					)
				)
			end
			e:SetWaveformKeys(out)
		end
		e.Parent = workspace
		e:Play()
		Debris:AddItem(e, 8)
	end)
end

local function viaMotor(strength: number, seconds: number)
	local input = Enum.UserInputType.Gamepad1
	pcall(function()
		if
			HapticService:IsVibrationSupported(input)
			and HapticService:IsMotorSupported(input, Enum.VibrationMotor.Large)
		then
			HapticService:SetMotor(input, Enum.VibrationMotor.Large, math.clamp(strength * Settings.intensity, 0, 1))
			task.delay(seconds, function()
				HapticService:SetMotor(input, Enum.VibrationMotor.Large, 0)
			end)
		end
	end)
end

-- name: Tick Pulse Hand Crank Hit Sway Purr Rumble RumbleLow
function Haptics.play(name: string, seconds: number?)
	if Settings.intensity <= 0 then
		return
	end
	local ok: boolean
	if name == "Tick" then
		ok = viaEffect(name, nil, true)
		if not ok then
			viaMotor(0.3, 0.08)
		end
		return
	end
	local keys = PRESETS[name]
	local dur = (seconds or 1) * 1000
	if name == "Rumble" then
		keys = noise(dur, 0.45, 1)
	elseif name == "RumbleLow" then
		keys = noise(dur, 0.12, 0.35)
	end
	if not keys then
		return
	end
	ok = viaEffect(name, keys, false)
	if not ok then
		viaMotor(if name == "Rumble" or name == "Hit" then 0.9 else 0.35, dur / 1000)
	end
end

return Haptics
