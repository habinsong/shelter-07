--!strict
-- 벽시계(Blender 모델). 빨간 바늘이 하루(60초)에 한 바퀴 돈다.
local Models = require(script.Parent.Models)

local SoundLoops = require(script.Parent.SoundLoops)
local Clock = {}
local setHand: ((angleCcw: number) -> ())?

function Clock.build(parent: Model, z: number)
	local m = Models.spawn(parent, "Clock", CFrame.new(0, 11.6, z) * CFrame.Angles(0, math.pi, 0))
	m:ScaleTo(0.85) -- 천장 보 끝에 닿지 않게
	SoundLoops.add(Models.mesh(m, "Clock_Case"), "Clockwork")
	setHand = Models.needle(m, "Clock_Hand")
end

function Clock.update(fraction: number)
	if setHand then
		setHand(-2 * math.pi * fraction)
	end
end

return Clock
