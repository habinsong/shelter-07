--!strict
-- 게임 속 AR 렌즈: 켜져 있는 동안 ArTag 오브젝트에 윤곽 층을 겹치고, 글(ArText)이 있으면 위에 띄운다.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Palette = require(ReplicatedStorage.Shared.Config.Palette)
local Type = require(ReplicatedStorage.Shared.Config.Typography)

local ArLens = {}
local player = Players.LocalPlayer
local marks: { [Instance]: { Instance | RBXScriptConnection } } = {}

-- 부족한 설비와 탄소 없는 전기원은 연두, 위험과 디젤은 빨강
local function colorFor(inst: Instance): Color3
	local kind = inst:GetAttribute("ArKind")
	if kind == "Need" or kind == "Bulkhead" or (kind == "Power" and inst:GetAttribute("ArClean") == true) then
		return Palette.Safe
	end
	return Palette.Warn
end

local function label(inst: BasePart): (BillboardGui, RBXScriptConnection)
	local gui = Instance.new("BillboardGui")
	gui.Name = "ArText"
	gui.Adornee = inst
	gui.AlwaysOnTop = true
	gui.Size = UDim2.fromOffset(150, 32)
	gui.StudsOffsetWorldSpace = Vector3.new(0, inst.Size.Y / 2 + 1.2, 0)
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Palette.Rubber
	text.BackgroundTransparency = 0.15
	text.BorderSizePixel = 0
	text.FontFace = Type.stencil
	text.TextSize = 18
	text.TextColor3 = colorFor(inst)
	text.Parent = gui
	local function sync()
		text.Text = tostring(inst:GetAttribute("ArText") or "")
	end
	sync()
	gui.Parent = inst
	return gui, inst:GetAttributeChangedSignal("ArText"):Connect(sync)
end

-- 투명한 분출구도 벽 너머에서 정확히 짚을 수 있도록 중심점은 남기고 테두리만 깜박인다.
local function beacon(inst: BasePart): (BillboardGui, Tween)
	local gui = Instance.new("BillboardGui")
	gui.Name = if inst:GetAttribute("ArKind") == "Bulkhead" then "ArLever" else "ArLeak"
	gui.AlwaysOnTop = true
	gui.Adornee = inst
	gui.Size = UDim2.fromOffset(44, 44)
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(10, 10)
	dot.BackgroundColor3 = Palette.Fluorescent
	dot.BorderSizePixel = 0
	dot.Rotation = 45
	dot.Parent = gui
	local edge = Instance.new("UIStroke")
	edge.Color = colorFor(inst)
	edge.Thickness = 3
	edge.Parent = dot
	local pulse = dot:Clone()
	pulse.BackgroundTransparency = 1
	pulse.Size = UDim2.fromOffset(21, 21)
	pulse.Parent = gui
	local tween = TweenService:Create(pulse.UIStroke, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Transparency = 1,
		Color = Palette.Fluorescent,
	})
	gui.Parent = inst
	tween:Play()
	return gui, tween
end

local function add(inst: Instance)
	if marks[inst] or not inst:IsA("BasePart") then
		return
	end
	local kind = inst:GetAttribute("ArKind")
	if kind == "Breach" or kind == "Flood" or kind == "Bulkhead" then
		local gui, tween = beacon(inst)
		marks[inst] = { tween, gui }
		if kind == "Bulkhead" then
			local lever = Instance.new("Highlight")
			lever.Name = "ArLeverOutline"
			lever.Adornee = inst
			lever.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			lever.FillColor = Palette.Safe
			lever.OutlineColor = Palette.Fluorescent
			lever.FillTransparency = 0.15
			lever.Parent = inst
			local flash = TweenService:Create(lever, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
				FillTransparency = 0.95,
				OutlineTransparency = 0.65,
			})
			flash:Play()
			table.insert(marks[inst], flash)
			table.insert(marks[inst], lever)
		end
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
	marks[inst] = { h }
	if inst:GetAttribute("ArText") then
		local gui, conn = label(inst)
		table.insert(marks[inst], gui)
		table.insert(marks[inst], conn)
	end
end

local function remove(inst: Instance)
	local list = marks[inst]
	if not list then
		return
	end
	marks[inst] = nil
	for _, x in list do
		if typeof(x) == "Instance" then
			x:Destroy()
		else
			(x :: RBXScriptConnection):Disconnect()
		end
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
	sync()
end

return ArLens
