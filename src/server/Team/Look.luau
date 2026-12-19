--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Look = require(ReplicatedStorage.Shared.Config.Look)
local AssetIds = require(ReplicatedStorage.Shared.Config.AssetIds)
local Wear = require(ReplicatedStorage.Shared.Util.Wear)
local fit = require(script.Parent.WearRig)
local M = {}

-- ServerStorage가 없는 Rojo 빌드도 같은 승인 모델을 쓴다.
local function prepare()
	local folder = ServerStorage:FindFirstChild("SixtyModels")
	local src = folder and folder:FindFirstChild("Wear07")
	if not src then
		src = game:GetService("InsertService"):LoadAsset(AssetIds.Wear07)
	end
	local library = Instance.new("Folder")
	library.Name = "Wear07"
	for _, obj in src:GetDescendants() do
		if obj:IsA("MeshPart") then
			local template = obj:Clone()
			template:ClearAllChildren()
			template.Anchored = true
			template.Parent = library
		end
	end
	if not Wear.load(library) then
		library:Destroy()
		error("Wear07에 필요한 메시가 없습니다")
	end
	library.Parent = ReplicatedStorage
end

function M.apply(p: Player)
	local char = p.Character
	if not char or not Wear.ready() then
		return
	end
	local frames = fit(char)
	if not frames then
		return
	end
	local folder = char:FindFirstChild("SixtyWear") or Instance.new("Folder")
	folder.Name = "SixtyWear"
	if not Wear.dress(folder, Look.read(p), frames) then
		return
	end
	folder.Parent = char
	-- 보이지 않는 원본 리그가 애니메이션과 충돌을 계속 담당한다.
	for _, frame in frames do
		local anchor = frame.anchor
		if anchor then
			anchor.Transparency = 1
		end
	end
	for _, d in char:GetChildren() do
		if
			d:IsA("Shirt")
			or d:IsA("Pants")
			or d:IsA("ShirtGraphic")
			or d:IsA("Accessory")
			or d.Name == "SixtyFacePlate"
		then
			d:Destroy()
		elseif d.Name == "Head" then
			for _, child in d:GetChildren() do
				if child:IsA("Decal") then
					child.Transparency = 1
				end
			end
		end
	end
end

function M.set(p: Player, field: string, index: any)
	local max = (Look.fields :: { [string]: number })[field]
	if
		not max
		or typeof(index) ~= "number"
		or index % 1 ~= 0
		or index < 1
		or index > max
		or p:GetAttribute(field) == index
	then
		return
	end
	p:SetAttribute(field, index)
	M.apply(p)
end

function M.start()
	local function hook(p: Player)
		for key, v in Look.read(p) do
			if p:GetAttribute(key) == nil then
				p:SetAttribute(key, v)
			end
		end
		p.CharacterAppearanceLoaded:Connect(function(char)
			if char ~= p.Character then
				return
			end
			local old = char:FindFirstChild("SixtyWear")
			if old then
				old:Destroy()
			end
			M.apply(p)
		end)
		if p.Character then
			task.defer(M.apply, p)
		end
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	task.spawn(function()
		local ok, reason = pcall(prepare)
		if not ok then
			warn("Wear07", reason)
			return
		end
		for _, p in Players:GetPlayers() do
			M.apply(p)
		end
	end)
end
return M
