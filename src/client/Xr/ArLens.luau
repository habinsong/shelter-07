--!strict
-- 게임 속 AR 렌즈: 켜져 있는 동안 ArTag 오브젝트에 윤곽 층을 겹쳐 보여준다.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Config.Palette)

local ArLens = {}
local player = Players.LocalPlayer
local marks: { [Instance]: Highlight } = {}

local function colorFor(inst: Instance): Color3
	return if inst:GetAttribute("ArKind") == "Need" then Palette.Safe else Palette.Warn
end

local function add(inst: Instance)
	if marks[inst] or not inst:IsA("BasePart") then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "ArMark"
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.FillColor = colorFor(inst)
	h.OutlineColor = colorFor(inst)
	h.FillTransparency = 0.75
	h.OutlineTransparency = 0
	h.Adornee = (inst.Parent and inst.Parent:IsA("Model") and inst.Parent ~= workspace.Shelter) and inst.Parent or inst
	h.Parent = inst
	marks[inst] = h
end

local function remove(inst: Instance)
	local h = marks[inst]
	if h then
		h:Destroy()
		marks[inst] = nil
	end
end

local function sync()
	local on = player:GetAttribute("ArOn") == true
	if on then
		for _, inst in CollectionService:GetTagged("ArTag") do
			add(inst)
		end
	else
		for inst in table.clone(marks) do
			remove(inst)
		end
	end
end

function ArLens.start()
	player:GetAttributeChangedSignal("ArOn"):Connect(sync)
	CollectionService:GetInstanceAddedSignal("ArTag"):Connect(function(inst)
		if player:GetAttribute("ArOn") then
			add(inst)
		end
	end)
	CollectionService:GetInstanceRemovedSignal("ArTag"):Connect(remove)
end

return ArLens
