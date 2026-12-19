--!strict
-- 캐릭터 외형: 피부, 얼굴, 머리(모양/색), 상의(종류/색), 하의(종류/색).
-- 선택은 Player 속성(인덱스)에 저장하고 캐릭터에 입힌다. 머리와 겉옷 부품은 Blender 모델 Wear에서 가져와
-- 캐릭터 부위 크기에 맞춰 늘린 뒤 용접한다. 기본 옷과 기존 액세서리는 걷어낸다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Look = require(ReplicatedStorage.Shared.Config.Look)
local FaceDraw = require(ReplicatedStorage.Shared.Util.FaceDraw)

local M = {}

local FIELDS: { [string]: number } = {
	LookSkin = #Look.skins,
	LookShirt = #Look.shirts,
	LookPants = #Look.pants,
	LookFace = #Look.faces,
	LookHair = #Look.hairs,
	LookHairColor = #Look.hairColors,
	LookTop = #Look.tops,
	LookBottom = #Look.bottoms,
}

local function pick(p: Player, field: string): number
	local v = p:GetAttribute(field)
	if typeof(v) == "number" and v >= 1 and v <= FIELDS[field] and v % 1 == 0 then
		return v
	end
	return 1
end

local function paint(char: Model, names: { string }, color: Color3)
	for _, n in names do
		local part = char:FindFirstChild(n)
		if part and part:IsA("BasePart") then
			part.Color = color
		end
	end
end

-- Wear 모델을 만들 때 기준으로 삼은 부위 크기(축 순서 X, Y, Z). 실제 부위가 다르면 비율로 늘린다.
local REF = {
	Head = Vector3.new(1.171, 1.18, 1.151),
	UpperTorso = Vector3.new(1.303, 1.699, 0.842),
	LowerTorso = Vector3.new(1.326, 0.4075, 0.7185),
}
local ANCHOR: { [string]: string } =
	{ Hair = "Head", Cap = "Head", Hoodie = "UpperTorso", Jacket = "UpperTorso", Skirt = "LowerTorso" }

local function wearModel(): Model?
	local folder = ServerStorage:FindFirstChild("SixtyModels")
	local m = folder and folder:FindFirstChild("Wear")
	return if m and m:IsA("Model") then m else nil
end

local function anchorOf(partName: string): string
	for prefix, anchor in ANCHOR do
		if string.sub(partName, 1, #prefix) == prefix then
			return anchor
		end
	end
	return "Head"
end

-- 머리는 윗면이 평평해서 둥근 머리카락 안쪽으로 삐져나온다. 머리 부품만 조금 키운다.
local FIT = { Head = 1.2 }

-- 부품 하나를 앵커 부위에 용접한다.
local function attach(char: Model, folder: Folder, src: BasePart, model: Model, color: Color3, material: Enum.Material)
	local anchor = char:FindFirstChild(anchorOf(src.Name))
	if not anchor or not anchor:IsA("BasePart") then
		return
	end
	local ref = REF[anchor.Name]
	local fit = FIT[anchor.Name] or 1
	local k = Vector3.new(anchor.Size.X / ref.X, anchor.Size.Y / ref.Y, anchor.Size.Z / ref.Z) * fit
	local rel = model:GetPivot():ToObjectSpace(src.CFrame)
	local part = src:Clone()
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Size = src.Size * k
	part.Color = color
	part.Material = material
	local weld = Instance.new("Weld")
	weld.Part0 = anchor
	weld.Part1 = part
	weld.C0 = CFrame.new(rel.Position * k) * rel.Rotation
	weld.Parent = part
	part.Parent = folder
end

local function dim(c: Color3, f: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), f)
end

function M.apply(p: Player)
	local char = p.Character
	local head = char and char:FindFirstChild("Head")
	if not char or not head or not head:IsA("BasePart") then
		return
	end
	for _, d in char:GetChildren() do
		if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("Accessory") or d.Name == "SixtyWear" then
			d:Destroy()
		end
	end

	local skin = Look.skins[pick(p, "LookSkin")]
	local shirt = Look.shirts[pick(p, "LookShirt")]
	local pants = Look.pants[pick(p, "LookPants")]
	local top = Look.tops[pick(p, "LookTop")]
	local bottom = Look.bottoms[pick(p, "LookBottom")]
	local hairColor = Look.hairColors[pick(p, "LookHairColor")]
	local hair = Look.hairs[pick(p, "LookHair")]

	local colors = char:FindFirstChildOfClass("BodyColors")
	if colors then
		colors.HeadColor3 = skin
		colors.TorsoColor3 = shirt
		colors.LeftArmColor3 = skin
		colors.RightArmColor3 = skin
		colors.LeftLegColor3 = skin
		colors.RightLegColor3 = skin
	end
	-- 상의: 몸통과 위팔은 셔츠색, 아래팔은 소매 길이에 따라 셔츠색 또는 맨살
	paint(char, { "UpperTorso", "LeftUpperArm", "RightUpperArm" }, shirt)
	local sleeve = if top.sleeves == "long" then shirt else skin
	paint(char, { "LeftLowerArm", "RightLowerArm" }, sleeve)
	paint(char, { "LeftHand", "RightHand", "Head" }, skin)
	-- 하의
	paint(char, { "LowerTorso" }, pants)
	local upper = if bottom.legs == "none" then skin else pants
	local lower = if bottom.legs == "long" then pants else skin
	paint(char, { "LeftUpperLeg", "RightUpperLeg" }, upper)
	paint(char, { "LeftLowerLeg", "RightLowerLeg" }, lower)
	paint(char, { "LeftFoot", "RightFoot" }, Look.shoe)

	-- 머리와 겉옷 부품
	local folder = Instance.new("Folder")
	folder.Name = "SixtyWear"
	folder.Parent = char
	local wear = wearModel()
	if wear then
		local function put(list: { string }, color: (string) -> Color3, material: Enum.Material)
			for _, name in list do
				local src = wear:FindFirstChild(name, true)
				if src and src:IsA("BasePart") then
					attach(char, folder, src, wear, color(name), material)
				end
			end
		end
		put(hair.parts, function(n)
			return if n == "Cap_Brim" then dim(hairColor, 0.3) else hairColor
		end, Enum.Material.SmoothPlastic)
		put(top.parts, function(n)
			if n == "Hoodie_Cord" then
				return Color3.fromHex("EEF3F5")
			elseif n == "Jacket_Zip" then
				return Color3.fromHex("9AA6AE")
			end
			return shirt
		end, Enum.Material.SmoothPlastic)
		put(bottom.parts, function(n)
			return if n == "Skirt_Hem" then pants:Lerp(Color3.new(1, 1, 1), 0.5) else pants
		end, Enum.Material.SmoothPlastic)
	end

	-- 얼굴: 동적 머리는 얼굴이 텍스처에 구워져 있다. 텍스처를 비우고 머리 앞에 띄운 투명 판에 도형 얼굴을 얹는다.
	-- 판이 머리 앞면과 같은 평면이면 정면에서 깜빡이며 사라진다. 새 SurfaceGui는 몇 초 늦게 그려지므로
	-- 얼굴 종류가 그대로면 기존 판을 유지한다.
	if head:IsA("MeshPart") then
		head.TextureID = ""
	end
	for _, d in head:GetChildren() do
		if d:IsA("SurfaceAppearance") or (d:IsA("Decal") and d.Name == "face") then
			d:Destroy()
		end
	end
	local faceIndex = pick(p, "LookFace")
	local plate = char:FindFirstChild("SixtyFacePlate")
	if plate and plate:GetAttribute("Face") == faceIndex then
		return
	end
	if plate then
		plate:Destroy()
	end
	local facePlate = Instance.new("Part")
	facePlate.Name = "SixtyFacePlate"
	facePlate:SetAttribute("Face", faceIndex)
	facePlate.Size = Vector3.new(head.Size.X, head.Size.Y, 0.02)
	facePlate.Transparency = 1
	facePlate.CanCollide, facePlate.CanQuery, facePlate.CanTouch, facePlate.Massless = false, false, false, true
	facePlate.CFrame = head.CFrame * CFrame.new(0, 0, -(head.Size.Z / 2 + 0.02))
	local plateWeld = Instance.new("WeldConstraint")
	plateWeld.Part0, plateWeld.Part1 = head, facePlate
	plateWeld.Parent = facePlate
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SixtyFace"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(200, 200)
	gui.LightInfluence = 0
	gui.Parent = facePlate
	local square = Instance.new("Frame")
	square.AnchorPoint = Vector2.new(0.5, 0.5)
	square.Position = UDim2.fromScale(0.5, 0.5)
	square.Size = UDim2.fromScale(0.8, 0.8)
	square.BackgroundTransparency = 1
	square.Parent = gui
	FaceDraw.build(square, faceIndex, 5)
	facePlate.Parent = char
end

-- 클라이언트가 보낸 선택을 검사해서 저장한다. 범위를 벗어난 값은 버린다.
function M.set(p: Player, field: string, index: any)
	local max = FIELDS[field]
	if not max or typeof(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > max then
		return
	end
	p:SetAttribute(field, index)
	M.apply(p)
end

function M.start()
	local function hook(p: Player)
		for field in FIELDS do
			if p:GetAttribute(field) == nil then
				p:SetAttribute(field, 1)
			end
		end
		-- 처음 모습: 짧은 머리, 긴팔, 긴바지
		if p:GetAttribute("LookHair") == 1 then
			p:SetAttribute("LookHair", 2)
		end
		if p:GetAttribute("LookTop") == 1 then
			p:SetAttribute("LookTop", 2)
		end
		-- 기본 아바타는 외형을 나중에 한 번 더 입힌다. 직접 칠한 색이 덮이므로 잠시 뒤 다시 칠한다.
		p.CharacterAppearanceLoaded:Connect(function()
			M.apply(p)
			task.delay(1.5, M.apply, p)
		end)
		if p.Character then
			task.defer(M.apply, p)
		end
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
end

return M
