--!strict
-- 말풍선 대화. 오른쪽 위에 쌓이고 시간이 지나면 사라진다.
-- 인물: seoa(관측소 07 서아), doyun(도윤이의 일지), bami(고양이 밤이).
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Type = require(game:GetService("ReplicatedStorage").Shared.Config.Typography)
local Audio = require(script.Parent.Parent.Senses.Audio)
local Cartoon = require(script.Parent.Cartoon)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local Speech = {}

local NAMES = { seoa = "서아", doyun = "도윤이", bami = "밤이" }
local TAGS: { [string]: Color3 } = { seoa = C.water, doyun = C.warmth, bami = C.sun }
local MAX_STACK = 3
local FACE, FACE_GAP = 56, 10
-- 줄 폭에서 얼굴, 간격, 꼬리(7), 말풍선 좌우 안쪽 여백(24)을 뺀 글자 최대 폭
local TEXT_MAX = Zones.SPEECH_W - FACE - FACE_GAP - 7 - 24
local stack: Frame

function Speech.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Speech"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 5
	gui.Parent = Root.gui()
	Zones.fitTop(gui, "right")
	stack = Instance.new("Frame")
	stack.AnchorPoint = Vector2.new(1, 0)
	stack.Position = UDim2.new(1, -Zones.SPEECH_MARGIN, 0, 10)
	stack.Size = UDim2.fromOffset(Zones.SPEECH_W, 0)
	stack.AutomaticSize = Enum.AutomaticSize.Y
	stack.BackgroundTransparency = 1
	stack.Parent = gui
	Zones.onResize(function(vp)
		local y = if vp.X < Zones.COMPACT_W then 82 else 10
		stack.Position = UDim2.new(1, -Zones.SPEECH_MARGIN, 0, y)
	end)
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 10)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Right
	list.Parent = stack
end

local order = 0

-- who: 인물, head: 배지 문구(없으면 인물 이름), body: 대사.
function Speech.say(who: string, head: string?, body: string, seconds: number)
	order += 1
	if RunService:IsRunning() then
		if who == "doyun" then
			Audio.play2D("PageTurn", 0.5)
		elseif who == "seoa" then
			Audio.play2D("Radio", 0.4)
		elseif who == "bami" then
			Audio.play2D("Meow", 0.55)
		end
	end
	local old = {}
	for _, c in stack:GetChildren() do
		if c:IsA("Frame") then
			table.insert(old, c)
		end
	end
	local maxStack = if Zones.isCompact() then 2 else MAX_STACK
	if #old >= maxStack then
		table.sort(old, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		while #old >= maxStack do
			local drop = table.remove(old, 1)
			if drop then
				drop:Destroy()
			end
		end
	end

	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Size = UDim2.fromOffset(0, 0)
	row.AutomaticSize = Enum.AutomaticSize.XY
	row.Parent = stack
	local across = Instance.new("UIListLayout")
	across.FillDirection = Enum.FillDirection.Horizontal
	across.VerticalAlignment = Enum.VerticalAlignment.Top
	across.Padding = UDim.new(0, FACE_GAP)
	across.SortOrder = Enum.SortOrder.LayoutOrder
	across.Parent = row
	local scale = Instance.new("UIScale")
	scale.Scale = 0.88
	scale.Parent = row
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.LayoutOrder = 1
	holder.Size = UDim2.fromOffset(0, 0)
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.Parent = row

	local _, bubble = Cartoon.bubble(holder, C.paper)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = bubble
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 5)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = bubble

	local tag = Cartoon.pill(bubble, head or NAMES[who] or who, TAGS[who] or C.header, 13, 8)
	tag.LayoutOrder = 1

	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.LayoutOrder = 2
	text.Size = UDim2.fromOffset(0, 0)
	text.AutomaticSize = Enum.AutomaticSize.XY
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(TEXT_MAX, math.huge)
	limit.Parent = text
	text.TextWrapped = true
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.FontFace = Type.body
	text.TextSize = 16
	text.LineHeight = 1.25
	text.TextColor3 = C.ink
	text.Text = Cartoon.lines(body)
	text.Parent = bubble

	local face = Cartoon.face(row, who, FACE)
	face.LayoutOrder = 2

	task.delay(seconds, function()
		if row.Parent then
			row:Destroy()
		end
	end)
end

return Speech
