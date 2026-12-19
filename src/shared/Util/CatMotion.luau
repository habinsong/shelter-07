--!strict
-- 서버의 쓰다듬기 위치와 클라이언트의 보행에 같은 시간표를 쓴다.
local CatMotion = {}
local RISE, RAMP, SETTLE = 0.48, 0.32, 0.56

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- 바닥 기준 피벗, 일어선 정도, 발걸음 거리, 보행 강도, 휴식 진입 여부
function CatMotion.sample(cat: Model, now: number): (CFrame, number, number, number, boolean)
	local origin: CFrame = cat:GetAttribute("WalkFrom")
	local delta: Vector3 = cat:GetAttribute("WalkTo") - origin.Position
	local speed: number = cat:GetAttribute("WalkSpeed")
	local elapsed = now - cat:GetAttribute("WalkStart")
	-- 원본 모델의 코는 로컬 -X를 향한다.
	local facing = -origin.RightVector
	local angle = math.atan2(facing:Cross(delta).Y, facing:Dot(delta))
	local turnTime = math.abs(angle) / 3.5
	local duration = delta.Magnitude / speed + RAMP
	local stop = math.min(cat:GetAttribute("WalkStop") or math.huge, RISE + turnTime + duration)
	local t = math.clamp(elapsed, 0, stop)
	local turn = if turnTime > 0 then ease((t - RISE) / turnTime) else 0
	local walk = math.clamp(t - RISE - turnTime, 0, duration)

	-- 등가속·등속·등감속 구간을 적분해 프레임 속도와 무관하게 목적지에 닿는다.
	local distance = if walk < RAMP
		then speed * walk ^ 2 / (2 * RAMP)
		elseif walk > duration - RAMP then delta.Magnitude - speed * (duration - walk) ^ 2 / (2 * RAMP)
		else speed * (walk - RAMP / 2)
	local root = (origin + delta.Unit * distance) * CFrame.Angles(0, angle * turn, 0)
	local down = ease((elapsed - stop) / SETTLE)
	local stand = ease(t / RISE) * (1 - down)
	local weight = math.min(1, walk / RAMP, (duration - walk) / RAMP)
	local pivotStep = math.sin(math.pi * turn) * math.min(1, math.abs(angle))
	return root, stand, distance + math.abs(angle) * turn, (weight + pivotStep) * (1 - down), down == 1
end

return CatMotion
