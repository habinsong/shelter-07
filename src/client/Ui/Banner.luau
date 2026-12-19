--!strict
-- 이벤트가 시작되면 목표 카드 아래 상단 중앙에 알림 배너가 나타났다 사라진다(화면 정중앙 시야 방해 금지).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Audio = require(script.Parent.Parent.Senses.Audio)
local Cartoon = require(script.Parent.Cartoon)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local Banner = {}

local SHOW_SECONDS = 4.2
local EVENTS: { [string]: { title: string, sub: string?, color: Color3 } } = {
	Heat = { title = "폭염 경보", sub = "하수처리실로 대피", color = C.warmth },
	Flood = { title = "침수 발생", sub = "누수 지점 봉쇄", color = C.water },
	Blackout = { title = "정전 발생", sub = "기계실 전력 복구", color = C.night },
	Storm = { title = "폭풍 접근", sub = "환기구와 터빈 점검", color = C.dusk },
	Forecast = { title = "기상 예보 수신", sub = "통신실 라디오 응답", color = C.sky },
	Breach = { title = "격벽 균열", sub = "허브 격벽 봉쇄", color = C.red },
	UnlockVr = { title = "실감실 개방", sub = "주방 남쪽 통로", color = C.dusk },
	UnlockHatch = { title = "해치 개방", sub = "허브 북쪽 통로", color = C.dusk },
	Choice = { title = "긴급 결정", sub = "선택지 투표 진행", color = C.sun },
}
local SIDE_PAD = 22
local TOP_Y = 82

local EVENT_LABEL = { Heat = "폭염", Flood = "침수", Storm = "폭풍", Blackout = "정전", Breach = "균열" }

local function forecastText(name: string): { title: string, sub: string?, color: Color3 }?
	local list = name:match("^Forecast:(.*)$")
	if not list then
		return nil
	end
	local labels = {}
	for key in list:gmatch("[^,]+") do
		table.insert(labels, EVENT_LABEL[key] or key)
	end
	return {
		title = "내일 기상 예보",
		sub = if #labels > 0 then table.concat(labels, ", ") else "특이 기상 없음",
		color = C.sky,
	}
end

function Banner.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Banner"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 6
	gui.Parent = Root.gui()
	Zones.fit(gui)

	local current: Frame? = nil
	Remotes.get("Notice").OnClientEvent:Connect(function(name: string)
		local e = forecastText(name) or EVENTS[name]
		if not e then
			return
		end
		if current and current.Parent then
			current:Destroy()
			current = nil
		end
		Audio.play2D("Alert", 0.5)
		local function at(y: number): UDim2
			return UDim2.new(0.5, 0, 0, y)
		end
		local plate = Cartoon.box(gui, UDim2.fromOffset(0, 0), at(TOP_Y - 28), e.color, 12, 2.5)
		plate.AnchorPoint = Vector2.new(0.5, 0)
		plate.AutomaticSize = Enum.AutomaticSize.XY
		current = plate

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, SIDE_PAD)
		pad.PaddingRight = UDim.new(0, SIDE_PAD)
		pad.PaddingTop = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 8)
		pad.Parent = plate

		local list = Instance.new("UIListLayout")
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.Padding = UDim.new(0, 2)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = plate

		local fg = Cartoon.contrastText(e.color)
		local head = Cartoon.text(plate, e.title, 22, fg)
		head.LayoutOrder = 1
		head.AutomaticSize = Enum.AutomaticSize.XY
		head.Size = UDim2.fromOffset(0, 0)
		head.TextWrapped = true
		local hLim = Instance.new("UISizeConstraint")
		hLim.MaxSize = Vector2.new(340, math.huge)
		hLim.Parent = head
		if e.sub then
			local sub = Cartoon.text(plate, e.sub, 14, fg)
			sub.LayoutOrder = 2
			sub.FontFace = Type.body
			sub.AutomaticSize = Enum.AutomaticSize.XY
			sub.Size = UDim2.fromOffset(0, 0)
			sub.TextWrapped = true
			local sLim = Instance.new("UISizeConstraint")
			sLim.MaxSize = Vector2.new(340, math.huge)
			sLim.Parent = sub
		end
		TweenService:Create(plate, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Position = at(TOP_Y) }):Play()
		task.delay(SHOW_SECONDS, function()
			if not plate.Parent then
				return
			end
			local out = TweenService:Create(plate, TweenInfo.new(0.22), { Position = at(TOP_Y - 34) })
			out:Play()
			out.Completed:Wait()
			if plate.Parent then
				plate:Destroy()
			end
			if current == plate then
				current = nil
			end
		end)
	end)
end

return Banner
