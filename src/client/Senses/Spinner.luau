--!strict
-- 서버가 Spinner 태그와 SpinRate(rad/s)를 붙인 파트를 제자리에서 돌린다.
-- 회전은 클라이언트에서만 적분한다. 서버가 매 프레임 CFrame을 바꾸면 끊겨 보인다.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Spinner = {}

type Entry = { base: CFrame, angle: number }

function Spinner.start()
	local active: { [BasePart]: Entry } = {}
	local function add(inst: Instance)
		if inst:IsA("BasePart") and not active[inst] then
			active[inst] = { base = inst.CFrame, angle = 0 }
		end
	end
	CollectionService:GetInstanceAddedSignal("Spinner"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Spinner"):Connect(function(inst)
		if inst:IsA("BasePart") and active[inst] then
			inst.CFrame = active[inst].base
			active[inst] = nil
		end
	end)
	for _, inst in CollectionService:GetTagged("Spinner") do
		add(inst)
	end
	RunService.Heartbeat:Connect(function(dt: number)
		for part, e in active do
			local rate = part:GetAttribute("SpinRate")
			if typeof(rate) == "number" and rate ~= 0 then
				e.angle += rate * dt
				part.CFrame = e.base * CFrame.Angles(0, 0, e.angle)
			end
		end
	end)
end

return Spinner
