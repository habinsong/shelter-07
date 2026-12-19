--!strict
local Models = require(script.Parent.Models)

local Chairs = {}
local seats: { [string]: { chair: Model, hit: Part, room: Model, collision: Instance } } = {}
local burned = false

function Chairs.place(room: Model, collision: Instance, hitName: string, cf: CFrame)
	local chair = Models.spawn(room, "VrChair", cf)
	local hit =
		Models.hitbox(collision, hitName, Vector3.new(3.4, 3.2, 3), CFrame.new(cf.Position + Vector3.yAxis * 1.6))
	seats[hitName] = { chair = chair, hit = hit, room = room, collision = collision }
end

function Chairs.burned(): boolean
	return burned
end

-- 판이 바뀌면 원래 방과 충돌 폴더에 그대로 돌려놓는다.
function Chairs.setBurned(value: boolean)
	burned = value
	for _, seat in seats do
		seat.chair.Parent = if value then nil else seat.room
		seat.hit.Parent = if value then nil else seat.collision
	end
end

return Chairs
