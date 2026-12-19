--!strict
-- 엔딩 기록 카드: 날짜별 탄소 막대, 최종 탄소와 청정 전력 요약, 발전원 사실 한 줄.
-- 넓은 화면에서는 Ending과 좌우 대칭, 좁은 화면에서는 상하 스택으로 자동 전환된다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Balance = require(ReplicatedStorage.Shared.Config.Balance)
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Cartoon = require(script.Parent.Cartoon)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local Debrief = {}

-- 출처: PRD 01-research/climate-facts.md (발전원별 생애주기 배출 순서 및 탄소 누적)
local FACT = "발전원별 탄소 배출은 석탄, 가스, 태양광, 풍력 순으로 줄어듭니다."
local FACT_CLEAN = "한번 쌓인 탄소는 대기 중에 오래 남습니다. 재생에너지 전환이 공기를 지킵니다."
local FACT_LOCKED = "탄소가 위험선을 넘어 해치를 열 수 없으니, 다음엔 청정 전력을 늘려야 합니다."
local SAD_HEADER = Color3.fromHex("4A1B17")
local LOCKED_CARBON = Balance.Climate.lockedCarbon
local W, H = 340, 292
local GAP = 14
local WIDE_MIN = 600
local CHART_Y, CHART_H = 56, 120

local function barColor(v: number): Color3
	if v >= LOCKED_CARBON then
		return C.red
	elseif v >= 40 then
		return C.sun
	end
	return C.green
end

local function placeResponsive(card: Frame, scale: UIScale)
	local vp = Zones.viewport()
	local top = Zones.topInset()
	local availH = math.max(200, vp.Y - top - 28)
	local midY = math.floor(top / 2)
	if vp.X >= WIDE_MIN and vp.X >= vp.Y then
		local s = math.clamp(math.min((vp.X - 32) / (W * 2 + GAP), availH / H), 0.45, 1)
		scale.Scale = s
		card.AnchorPoint = Vector2.new(0, 0.5)
		card.Position = UDim2.new(0.5, math.floor(GAP * s / 2), 0.5, midY)
	else
		local s = math.clamp(math.min((vp.X - 24) / W, availH / (H * 2 + GAP)), 0.45, 1)
		scale.Scale = s
		card.AnchorPoint = Vector2.new(0.5, 0)
		card.Position = UDim2.new(0.5, 0, 0.5, midY + math.floor(GAP * s / 2))
	end
end

local function bars(parent: Instance, values: { number })
	local area = Instance.new("Frame")
	area.BackgroundColor3 = C.ink
	area.BorderSizePixel = 0
	area.Position = UDim2.fromOffset(16, CHART_Y)
	area.Size = UDim2.fromOffset(W - 32, CHART_H)
	area.Parent = parent
	Cartoon.round(area, 10)

	local mid = Instance.new("Frame")
	mid.BackgroundColor3 = Color3.fromHex("2E3942")
	mid.BorderSizePixel = 0
	mid.Position = UDim2.new(0, 8, 0.5, 0)
	mid.Size = UDim2.new(1, -16, 0, 1)
	mid.Parent = area

	local n = math.max(#values, 1)
	local gap = if n > 10 then 3 else 5
	local innerW = W - 32
	local bw = math.max(8, math.floor((innerW - gap * (n + 1)) / n))
	local totalW = n * bw + (n - 1) * gap
	local startX = math.floor((innerW - totalW) / 2)
	local compactLabel = n > 8
	for i, v in values do
		local h = math.max(5, math.floor((CHART_H - 16) * math.clamp(v, 0, 100) / 100))
		local b = Instance.new("Frame")
		b.BackgroundColor3 = barColor(v)
		b.BorderSizePixel = 0
		b.AnchorPoint = Vector2.new(0, 1)
		b.Position = UDim2.fromOffset(startX + (i - 1) * (bw + gap), CHART_H - 6)
		b.Size = UDim2.fromOffset(bw, h)
		b.ZIndex = 2
		b.Parent = area
		Cartoon.round(b, 4)

		local day = Instance.new("TextLabel")
		day.BackgroundTransparency = 1
		day.FontFace = Type.body
		day.TextSize = if compactLabel then 10 else 11
		day.TextColor3 = C.muted
		day.Text = if compactLabel then tostring(i) else tostring(i) .. "일"
		day.Position = UDim2.fromOffset(16 + startX + (i - 1) * (bw + gap), CHART_Y + CHART_H + 4)
		day.Size = UDim2.fromOffset(bw, 15)
		day.Parent = parent
	end
end

local function parse(history: string): { number }
	local out = {}
	for token in history:gmatch("[^,]+") do
		table.insert(out, tonumber(token) or 0)
	end
	return out
end

function Debrief.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Debrief"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 7
	gui.Parent = Root.gui()
	local state = ReplicatedStorage:WaitForChild("ShelterState")

	local card = Cartoon.box(gui, UDim2.fromOffset(W, H), UDim2.fromScale(0.5, 0.5), C.paper, 14, 2.5)
	card.ClipsDescendants = true
	card.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = card
	Zones.onResize(function()
		placeResponsive(card, scale)
	end)

	local bar = Cartoon.headerBar(card, 44, 14)

	local head = Cartoon.text(bar, "날짜별 탄소 기록", 17, Color3.new(1, 1, 1))
	head.Position = UDim2.fromOffset(16, 0)
	head.Size = UDim2.fromOffset(180, 44)
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.ZIndex = 2

	local sharePill, shareText = Cartoon.pill(bar, "청정 전력 0%", C.green, 12, 9)
	sharePill.AnchorPoint = Vector2.new(1, 0.5)
	sharePill.Position = UDim2.new(1, -12, 0.5, 0)
	sharePill.ZIndex = 2

	local summary = Cartoon.box(card, UDim2.fromOffset(W - 32, 38), UDim2.fromOffset(16, 200), C.paperDim, 9, 0)
	local carbonStat = Cartoon.text(summary, "최종 탄소 0", 14, C.ink)
	carbonStat.Position = UDim2.fromOffset(12, 0)
	carbonStat.Size = UDim2.new(0.5, -12, 1, 0)
	carbonStat.TextXAlignment = Enum.TextXAlignment.Left

	local cleanStat = Cartoon.text(summary, "청정 비율 0%", 14, C.header)
	cleanStat.Position = UDim2.new(0.5, 0, 0, 0)
	cleanStat.Size = UDim2.new(0.5, -12, 1, 0)
	cleanStat.TextXAlignment = Enum.TextXAlignment.Right

	local fact = Instance.new("TextLabel")
	fact.BackgroundTransparency = 1
	fact.FontFace = Type.body
	fact.TextSize = 13
	fact.TextColor3 = C.muted
	fact.TextWrapped = true
	fact.TextXAlignment = Enum.TextXAlignment.Left
	fact.TextYAlignment = Enum.TextYAlignment.Center
	fact.Text = FACT
	fact.Position = UDim2.fromOffset(16, 246)
	fact.Size = UDim2.fromOffset(W - 32, 34)
	fact.Parent = card

	local function setHeaderColor(col: Color3)
		bar.BackgroundColor3 = col
		for _, child in bar:GetChildren() do
			if child:IsA("Frame") and child ~= sharePill then
				child.BackgroundColor3 = col
			end
		end
	end

	local chart: Instance? = nil
	local function fill(endingId: string?)
		if chart then
			chart:Destroy()
		end
		local values = parse(state:GetAttribute("CarbonHistory") or "")
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromScale(1, 1)
		holder.Parent = card
		bars(holder, values)
		chart = holder

		local lastCarbon = if #values > 0 then values[#values] else (state:GetAttribute("Carbon") or 0)
		local pct = state:GetAttribute("CleanShare") or 0
		local isLocked = endingId == "Locked" or lastCarbon >= LOCKED_CARBON
		local isClean = not isLocked
			and (endingId == "Transition" or endingId == "Garden" or endingId == "Frugal" or lastCarbon < 40)
		setHeaderColor(if isLocked then SAD_HEADER else C.header)
		sharePill.BackgroundColor3 = if isLocked then C.red else C.green
		shareText.Text = ("청정 전력 %d%%"):format(pct)
		shareText.TextColor3 = Cartoon.contrastText(sharePill.BackgroundColor3)
		carbonStat.Text = ("최종 탄소 %d"):format(lastCarbon)
		carbonStat.TextColor3 = if isLocked then C.red else C.ink
		cleanStat.Text = ("청정 비율 %d%%"):format(pct)
		fact.Text = if isLocked then FACT_LOCKED elseif isClean then FACT_CLEAN else FACT
		fact.TextColor3 = if isLocked then C.red elseif isClean then C.green else C.muted
		placeResponsive(card, scale)
	end

	Remotes.get("Ending").OnClientEvent:Connect(function(id: string)
		fill(id)
		card.Visible = true
	end)
	Remotes.get("Phase").OnClientEvent:Connect(function(phase: string)
		if phase == "Lobby" then
			card.Visible = false
		end
	end)
end

return Debrief
