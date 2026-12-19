--!strict
-- 카메라 흔들림(의사 햅틱). 햅틱 미지원 기기에서도 같은 사건을 전달한다.
local RunService = game:GetService("RunService")
local Settings = require(script.Parent.Settings)

local Shake = {}
local active: { { amp: number, dur: number, freq: number, t0: number, seed: number } } = {}
local seed = 0

function Shake.add(amp: number, dur: number, freq: number?)
	seed += 17
	table.insert(active, { amp = amp, dur = dur, freq = freq or 18, t0 = os.clock(), seed = seed })
end

function Shake.start()
	RunService:BindToRenderStep("SixtyShake", Enum.RenderPriority.Camera.Value + 1, function()
		local cam = workspace.CurrentCamera
		if not cam or #active == 0 then
			return
		end
		local now = os.clock()
		local x, y, z = 0, 0, 0
		for i = #active, 1, -1 do
			local s = active[i]
			local k = (now - s.t0) / s.dur
			if k >= 1 then
				table.remove(active, i)
			else
				local fade = math.sin(math.pi * math.clamp(k, 0, 1)) -- 부드럽게 올라갔다 내려옴
				local a = s.amp * fade * Settings.shake * (0.4 + Settings.intensity)
				x += math.noise(now * s.freq, s.seed) * a
				y += math.noise(now * s.freq, s.seed + 9) * a
				z += math.noise(now * s.freq, s.seed + 21) * a * 0.5
			end
		end
		cam.CFrame *= CFrame.Angles(x, y, z)
	end)
end

return Shake
