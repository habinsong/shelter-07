--!strict
-- Blender의 관절 원점과 염색 영역을 착용 모델과 미리보기에 공통으로 사용한다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Look = require(script.Parent.Parent.Config.Look)
local Fit = require(script.Parent.Parent.Config.WearFit)
local Wear = {}
local bounds: { [string]: { number } } = Fit.bounds
local pose: { [string]: { number } } = Fit.pose
local catalog: { [string]: { MeshPart } } = {}
local source: Instance? = nil

function Wear.load(model: Instance): boolean
	if model == source then
		return true
	end
	local entries: { [string]: { MeshPart } } = {}
	local missing = table.clone(bounds)
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") and missing[part.Name] then
			local style = string.split(part.Name, "_")[1]
			entries[style] = entries[style] or {}
			table.insert(entries[style], part)
			missing[part.Name] = nil
		end
	end
	if next(missing) then
		return false
	end
	source = model
	catalog = entries
	return true
end

function Wear.ready(): boolean
	if source and source.Parent then
		return true
	end
	local model = ReplicatedStorage:FindFirstChild("Wear07")
	if not model and not game:GetService("RunService"):IsRunning() then
		local folder = game:GetService("ServerStorage"):FindFirstChild("SixtyModels")
		model = folder and folder:FindFirstChild("Wear07")
	end
	return model ~= nil and Wear.load(model)
end

local cream = Color3.fromHex("FFF4D3")
local ink = Color3.fromHex("211922")
local function palette(v: { [string]: number }): { [string]: Color3 }
	local skin, hair = Look.skins[v.LookSkin], Look.hairColors[v.LookHairColor]
	local shirt, pants = Look.shirts[v.LookShirt], Look.pants[v.LookPants]
	return {
		Skin = skin,
		Rose = skin:Lerp(Color3.fromHex("9D3B32"), 0.52),
		Hair = hair,
		Strand = hair:Lerp(if v.LookHair == 6 then ink else cream, 0.16),
		Shirt = shirt,
		Rib = shirt:Lerp(ink, 0.32),
		Pants = pants,
		Fold = pants:Lerp(ink, 0.35),
		Stitch = pants:Lerp(cream, 0.64),
		Ink = ink,
		Ivory = cream,
		Boot = Color3.fromHex("724634"),
		Sole = Color3.fromHex("24262C"),
		Brass = Color3.fromHex("F1B660"),
		Tie = Color3.fromHex("EEA739"),
	}
end

function Wear.rest(joint: string): CFrame
	local p = pose[joint]
	return CFrame.new(-p[1], p[3], p[2]) * CFrame.Angles(0, 0, p[4])
end

export type Frame = { origin: CFrame, scale: Vector3, anchor: BasePart? }
local function place(part: MeshPart, joint: string, frame: Frame?)
	local b = bounds[part.Name]
	local k = if frame then frame.scale else Vector3.one
	local offset = Vector3.new(-b[1], b[3], b[2]) * k
	local anchor = if frame then frame.anchor else nil
	local cf = (if frame then frame.origin else Wear.rest(joint)) * CFrame.new(offset)
	part.Size = Vector3.new(b[4], b[6], b[5]) * k
	part.Anchored = anchor == nil
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	if anchor then
		part.CFrame = anchor.CFrame * cf
		local weld = Instance.new("Weld")
		weld.Part0 = anchor
		weld.Part1 = part
		weld.C0 = cf
		weld.Parent = part
	else
		part.CFrame = cf
	end
end

-- 기존 메시와 용접은 그대로 두고 달라진 옷만 교체한다.
function Wear.dress(parent: Instance, v: { [string]: number }, frames: { [string]: Frame }?, section: string?): boolean
	if not Wear.ready() then
		return false
	end
	local colors = palette(v)
	local bottom = Look.bottoms[v.LookBottom]
	local active =
		{ "Base", "Face" .. v.LookFace, Look.hairs[v.LookHair].style, Look.tops[v.LookTop].style, bottom.style }
	if bottom.socks then
		table.insert(active, bottom.socks)
	end
	local old: { [string]: MeshPart } = {}
	for _, item in parent:GetChildren() do
		if item:IsA("MeshPart") then
			old[item.Name] = item
		end
	end
	for _, style in active do
		for _, src in catalog[style] or {} do
			local tokens = string.split(src.Name, "_")
			local joint, dye = tokens[2], tokens[3]
			if section == "Head" and joint ~= "Head" then
				continue
			end
			if section == "Chest" and style ~= active[4] then
				continue
			end
			if section == "Hip" and style ~= bottom.style and style ~= bottom.socks then
				continue
			end
			local part = old[src.Name]
			if not part then
				part = src:Clone()
				part:ClearAllChildren()
				part.TextureID = ""
				part.Material = Enum.Material.SmoothPlastic
				place(part, joint, if frames then frames[joint] else nil)
			end
			part.Color = colors[dye]
			part.Parent = parent
			old[src.Name] = nil
		end
	end
	for _, item in old do
		item:Destroy()
	end
	return true
end
return Wear
