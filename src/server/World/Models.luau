--!strict
-- Blender에서 만든 모델을 월드에 놓는 유일한 통로.
-- 원본은 ServerStorage.SixtyModels에 있고, 없으면 AssetIds로 불러온다.
local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")
local Ctx = require(script.Parent.Parent.Core.Context)
local ModelStyle = require(script.Parent.ModelStyle)
local AssetIds = require(Ctx.Shared.Config.AssetIds)

local Models = {}
local cache: { [string]: Model } = {}

local function source(name: string): Model
	local hit = cache[name]
	if hit then
		return hit
	end
	local folder = ServerStorage:FindFirstChild("SixtyModels")
	local found = folder and folder:FindFirstChild(name)
	if found and found:IsA("Model") then
		cache[name] = found
		return found
	end
	local id = (AssetIds :: { [string]: number })[name]
	assert(id, "AssetIds에 없는 모델: " .. name)
	local loaded = InsertService:LoadAsset(id)
	local inner = loaded:GetChildren()[1]
	assert(inner and inner:IsA("Model"), "모델 구조가 다름: " .. name)
	inner.Name = name
	cache[name] = inner
	return inner
end

export type Opts = { name: string?, decor: boolean? }

-- 모델 복제본을 cf에 놓는다. 부품은 모두 고정되고 충돌은 끈다(충돌은 Models.hitbox가 맡는다).
function Models.spawn(parent: Instance, name: string, cf: CFrame, opts: Opts?): Model
	local m = source(name):Clone()
	m.Name = if opts and opts.name then opts.name else name
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.Massless = true
			ModelStyle.apply(d)
		end
	end
	m:PivotTo(cf)
	m.Parent = parent
	return m
end

function Models.mesh(model: Model, partName: string): MeshPart
	-- GLB는 각 MeshPart가 별도의 노드 모델 아래에 들어온다.
	local p = model:FindFirstChild(partName, true)
	assert(p and p:IsA("MeshPart"), "부품 없음: " .. model.Name .. "/" .. partName)
	return p
end

-- 보이지 않는 충돌 상자. 보이는 것은 모델이 맡는다.
function Models.hitbox(parent: Instance, name: string, size: Vector3, cf: CFrame): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = parent
	return p
end

-- 모델 피벗 기준 Z축 회전 부품(바늘·시침). 피벗 정면(-Z)에서 보아 반시계 각도(rad)로 돌린다.
-- 쉴 때 방향을 기준으로 하므로 메시가 위를 향하든 아니든 같은 식으로 쓴다.
function Models.needle(model: Model, partName: string): (angleCcw: number) -> ()
	local part = Models.mesh(model, partName)
	local pivot0 = model:GetPivot()
	local rel0 = pivot0:ToObjectSpace(part.CFrame)
	-- 쉴 때 바늘 끝 방향(정면에서 보아 반시계, 위가 0)
	local rest = math.atan2(rel0.Position.X, rel0.Position.Y)
	return function(angleCcw: number)
		local theta = -(angleCcw - rest)
		part.CFrame = model:GetPivot() * CFrame.Angles(0, 0, theta) * rel0
	end
end

return Models
