--!strict
-- 화면 하단 중앙 목표 카드: 현재 활성 목표를 모두 수집해 중복 시 몇 초 간격으로 Fade In/Out 순환 표시한다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Cartoon = require(script.Parent.Cartoon)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local Objective = {}

type Goal = {
	id: string,
	urgent: boolean,
	title: string,
	detail: string,
	target: Instance?,
}

local LOW = 55
local CARD_W, CARD_H = 304, 72
local CYCLE_SECONDS = 3.2
local FADE_OUT = 0.22
local FADE_IN = 0.25

local NEEDS = {
	{ key = "Air", target = "AirFilter", title = "공기 부족", detail = "기계실 환기 필터 가동" },
	{ key = "Water", target = "WaterPump", title = "식수 부족", detail = "하수처리실 펌프 가동" },
	{
		key = "Power",
		target = "Generator",
		title = "전력 부족",
		detail = "기계실 수동 발전 또는 디젤 가동",
	},
	{ key = "Warmth", target = "Stove", title = "온기 저하", detail = "주방 난로 불 지피기" },
	{ key = "Food", target = "Kitchen", title = "식량 부족", detail = "주방 조리대 요리" },
}

local function shelterPart(name: string, deep: boolean): Instance?
	local shelter = workspace:FindFirstChild("Shelter")
	return shelter and shelter:FindFirstChild(name, deep)
end

-- 현재 진행해야 할 모든 목표를 우선순위 순으로 수집한다.
local function collect(state: Instance): { Goal }
	local list: { Goal } = {}
	local phase = state:GetAttribute("Phase")
	if phase == "Lobby" or phase == "Ended" or phase == nil then
		return list
	end
	local function push(id: string, urgent: boolean, title: string, detail: string, target: Instance?)
		table.insert(list, { id = id, urgent = urgent, title = title, detail = detail, target = target })
	end
	-- 판 도중에 들어온 사람은 장치를 쓸 수 없으니 할 일 대신 언제 낄 수 있는지 알려 준다.
	if Root.me():GetAttribute("InRun") ~= true then
		push("Watch", false, "관전 중", "이번 판이 끝나면 참가 가능", nil)
		return list
	end

	if state:GetAttribute("ForecastOpen") == true then
		push("Forecast", true, "라디오 수신", "통신실 주파수 맞추기", shelterPart("Set", true))
	end
	if state:GetAttribute("Heat") == true then
		push("Heat", true, "폭염 경보", "하수처리실로 대피", shelterPart("WaterPump", true))
	end
	local breach = state:GetAttribute("Breach")
	if breach == "West" or breach == "East" then
		local title = if breach == "West" then "서쪽 공기 누출" else "동쪽 열기 누출"
		push(
			"Breach:" .. breach,
			true,
			title,
			"허브 문 옆 격벽 봉쇄",
			shelterPart("BulkheadBox" .. breach, true)
		)
	end
	local flood = shelterPart("Flood", false)
	if flood then
		push("Flood", true, "침수 발생", "누수 지점 봉쇄", flood)
	end
	local vent = shelterPart("Vent", false)
	if vent then
		push("Vent", true, "강풍 유입", "거주실 남쪽 환기구 닫기", vent)
	end
	if state:GetAttribute("Storm") == true and state:GetAttribute("TurbineBuilt") == true then
		if state:GetAttribute("TurbineBraked") ~= true then
			push("TurbineBrake", true, "터빈 과속", "해치 터빈 제동", shelterPart("Turbine", true))
		end
	end
	if state:GetAttribute("Blackout") == true then
		push("Blackout", true, "정전 발생", "기계실 전력 복구", shelterPart("Generator", true))
	end

	-- 부족한 자원은 모두 모아 낮은 수치 순으로 정렬한다.
	local lowNeeds: { { n: typeof(NEEDS[1]), val: number } } = {}
	for _, n in NEEDS do
		local v = state:GetAttribute(n.key) or 100
		if v < LOW then
			table.insert(lowNeeds, { n = n, val = v })
		end
	end
	table.sort(lowNeeds, function(a, b)
		return a.val < b.val
	end)
	for _, item in lowNeeds do
		push("Need:" .. item.n.key, item.val < 30, item.n.title, item.n.detail, shelterPart(item.n.target, true))
	end

	if state:GetAttribute("TurbineBroken") == true then
		push("TurbineBroken", true, "터빈 고장", "해치 터빈 수리", shelterPart("Turbine", true))
	end

	-- 긴급·부족 목표가 없을 때만 일반 목표를 추가한다.
	if #list == 0 then
		if (state:GetAttribute("Day") or 0) >= 3 then
			if (state:GetAttribute("SolarBuilt") or 0) < 2 then
				local idx = (state:GetAttribute("SolarBuilt") or 0) + 1
				push(
					"Solar" .. idx,
					false,
					"청정 설비",
					"해치 태양광 패널 설치",
					shelterPart("SolarPanel" .. idx, true)
				)
			elseif state:GetAttribute("TurbineBuilt") ~= true then
				push(
					"TurbineBuild",
					false,
					"청정 설비",
					"해치 풍력 터빈 설치",
					shelterPart("Turbine", true)
				)
			end
		end
		if phase == "Dusk" or phase == "Night" then
			local me = Root.me()
			local day = state:GetAttribute("Day")
			local hp = me:GetAttribute("Health") or 100
			local restTarget = if typeof(hp) == "number" and hp < 70 then "Hammock"
				elseif me:GetAttribute("Ritual_Tea") ~= day then "TeaSet"
				elseif me:GetAttribute("Ritual_Meal") ~= day then "Table"
				elseif me:GetAttribute("Ritual_Hammock") ~= day then "Hammock"
				else nil
			if restTarget then
				push("Rest", false, "휴식 시간", "차와 식사, 해먹으로 평온 회복", shelterPart(restTarget, true))
			end
		end
	end

	if #list == 0 then
		push("Calm", false, "대피소 안정", "설비 점검 및 대기", nil)
	end
	return list
end

local function hasBottomModal(): boolean
	local root = Root.gui()
	for _, name in { "Choice", "Tuner" } do
		local g = root:FindFirstChild(name)
		if g and g:IsA("ScreenGui") and g.Enabled and g:FindFirstChildOfClass("Frame") then
			return true
		end
	end
	return false
end

function Objective.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Objective"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 3
	gui.Parent = Root.gui()
	local state = ReplicatedStorage:WaitForChild("ShelterState")

	-- CanvasGroup에 4px 여유를 두어 윤곽선이 잘리지 않게 하고, 하단 중앙에 배치한다.
	local group = Instance.new("CanvasGroup")
	group.Name = "ObjectiveGroup"
	group.BackgroundTransparency = 1
	group.AnchorPoint = Vector2.new(0.5, 1)
	group.Position = UDim2.new(0.5, 0, 1, -14)
	group.Size = UDim2.fromOffset(CARD_W + 8, CARD_H + 8)
	group.GroupTransparency = 0
	group.Visible = false
	group.Parent = gui
	Zones.fitBox(group, CARD_W + 8, CARD_H + 8, 24, 24, false, 0.24)

	local card = Cartoon.box(group, UDim2.fromOffset(CARD_W, CARD_H), UDim2.fromOffset(4, 4), C.paper, 12, 2)
	local cardStroke = card:FindFirstChildOfClass("UIStroke") :: UIStroke

	local badge, badgeText = Cartoon.pill(card, "목표", C.header, 12, 8)
	badge.Position = UDim2.fromOffset(12, 10)

	local countPill, countText = Cartoon.pill(card, "1/2", C.paperDim, 12, 7)
	countPill.AnchorPoint = Vector2.new(1, 0)
	countPill.Position = UDim2.new(1, -12, 0, 10)
	countPill.Visible = false

	local title = Cartoon.text(card, "", 17, C.ink)
	title.Position = UDim2.fromOffset(58, 9)
	title.Size = UDim2.new(1, -112, 0, 24)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.TextTruncate = Enum.TextTruncate.AtEnd

	local detail = Instance.new("TextLabel")
	detail.BackgroundTransparency = 1
	detail.Position = UDim2.fromOffset(14, 38)
	detail.Size = UDim2.new(1, -28, 0, 26)
	detail.TextWrapped = true
	detail.TextXAlignment = Enum.TextXAlignment.Center
	detail.TextYAlignment = Enum.TextYAlignment.Center
	detail.FontFace = Type.body
	detail.TextSize = 14
	detail.TextColor3 = C.muted
	detail.Parent = card

	-- 난이도 쉬움(Easy)에서만 현재 표시 중인 목표 오브젝트를 노란 테두리로 반짝이게 표시한다.
	local mark = Instance.new("Highlight")
	mark.Name = "EasyObjectiveMark"
	mark.FillColor = Color3.fromHex("FFE033")
	mark.FillTransparency = 1
	mark.OutlineColor = Color3.fromHex("FFE033")
	mark.OutlineTransparency = 0
	mark.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	mark.Enabled = false
	mark.Parent = workspace

	RunService.Heartbeat:Connect(function()
		if not mark.Enabled then
			return
		end
		local blink = math.clamp(math.sin(os.clock() * 7) * 1.4 + 0.5, 0, 1)
		mark.OutlineTransparency = 1 - blink
	end)

	local function render(g: Goal, idx: number, total: number)
		badge.BackgroundColor3 = if g.urgent then C.red else C.header
		badgeText.Text = if g.urgent then "긴급" else "목표"
		badgeText.TextColor3 = Color3.new(1, 1, 1)
		title.Text = g.title
		title.TextColor3 = if g.urgent then C.red else C.ink
		detail.Text = g.detail
		cardStroke.Color = if g.urgent then C.red else C.ink
		cardStroke.Thickness = if g.urgent then 2.5 else 2
		countPill.Visible = total > 1
		if total > 1 then
			countText.Text = ("%d/%d"):format(idx, total)
			countText.TextColor3 = C.ink
		end
	end

	local function syncMark(target: Instance?)
		local showMark = state:GetAttribute("Difficulty") == "Easy"
			and state:GetAttribute("RunActive") == true
			and target ~= nil
		mark.Adornee = if showMark then target else nil
		mark.Enabled = showMark
	end

	local fadeTween: Tween? = nil
	local transitioning = false
	local function swapWithFade(g: Goal, idx: number, total: number)
		if transitioning then
			return
		end
		transitioning = true
		if fadeTween then
			fadeTween:Cancel()
		end
		local outTw = TweenService:Create(group, TweenInfo.new(FADE_OUT, Enum.EasingStyle.Quad), {
			GroupTransparency = 1,
		})
		fadeTween = outTw
		outTw:Play()
		outTw.Completed:Once(function(playback)
			if playback ~= Enum.PlaybackState.Completed then
				transitioning = false
				return
			end
			render(g, idx, total)
			syncMark(g.target)
			local inTw = TweenService:Create(group, TweenInfo.new(FADE_IN, Enum.EasingStyle.Quad), {
				GroupTransparency = 0,
			})
			fadeTween = inTw
			inTw:Play()
			inTw.Completed:Once(function()
				transitioning = false
			end)
		end)
	end

	local activeIndex = 1
	local lastShownKey = ""
	local lastCycleAt = os.clock()

	task.spawn(function()
		while true do
			local ph = state:GetAttribute("Phase")
			local visible = ph ~= "Lobby" and ph ~= "Ended" and ph ~= nil and not hasBottomModal()
			group.Visible = visible
			if not visible then
				syncMark(nil)
				task.wait(0.35)
				continue
			end

			local goals = collect(state)
			if #goals == 0 then
				group.Visible = false
				syncMark(nil)
				task.wait(0.35)
				continue
			end

			local now = os.clock()
			if #goals > 1 and now - lastCycleAt >= CYCLE_SECONDS and not transitioning then
				activeIndex = activeIndex % #goals + 1
				lastCycleAt = now
			elseif activeIndex > #goals then
				activeIndex = 1
				lastCycleAt = now
			end

			local g = goals[activeIndex]
			local key = g.id .. "|" .. tostring(g.urgent) .. "|" .. tostring(activeIndex) .. "/" .. tostring(#goals)
			if key ~= lastShownKey then
				local firstShow = lastShownKey == ""
				lastShownKey = key
				if firstShow then
					group.GroupTransparency = 0
					render(g, activeIndex, #goals)
					syncMark(g.target)
				else
					swapWithFade(g, activeIndex, #goals)
				end
			else
				syncMark(g.target)
			end
			task.wait(0.35)
		end
	end)
end

return Objective
