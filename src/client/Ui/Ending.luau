--!strict
-- 엔딩 화면: 어두운 배경 막 위에 결과 카드(결말 제목, 생존 일수, 장면, 뒷이야기, 복귀 안내)를 띄운다.
-- 넓은 화면에서는 Debrief와 좌우 대칭, 좁은 화면에서는 상하 스택으로 자동 전환된다.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Story = require(ReplicatedStorage.Shared.Config.Story)
local Audio = require(script.Parent.Parent.Senses.Audio)
local Cartoon = require(script.Parent.Cartoon)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local Ending = {}

local W, H = 340, 292
local GAP = 14
local WIDE_MIN = 600
local RETURN_SECONDS = 10

local SAD_HEADER = Color3.fromHex("4A1B17")

local ACCENT: { [string]: Color3 } = {
	Transition = C.green,
	Garden = C.green,
	Frugal = C.sky,
	Endure = C.sun,
	Locked = C.red,
	Silence = C.red,
}

local function placeResponsive(card: Frame, scale: UIScale)
	local vp = Zones.viewport()
	local top = Zones.topInset()
	local availH = math.max(200, vp.Y - top - 28)
	local midY = math.floor(top / 2)
	if vp.X >= WIDE_MIN and vp.X >= vp.Y then
		local s = math.clamp(math.min((vp.X - 32) / (W * 2 + GAP), availH / H), 0.45, 1)
		scale.Scale = s
		card.AnchorPoint = Vector2.new(1, 0.5)
		card.Position = UDim2.new(0.5, -math.floor(GAP * s / 2), 0.5, midY)
	else
		local s = math.clamp(math.min((vp.X - 24) / W, availH / (H * 2 + GAP)), 0.45, 1)
		scale.Scale = s
		card.AnchorPoint = Vector2.new(0.5, 1)
		card.Position = UDim2.new(0.5, 0, 0.5, midY - math.floor(GAP * s / 2))
	end
end

function Ending.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Ending"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 6
	gui.Parent = Root.gui()

	local backdrop = Instance.new("Frame")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromHex("11171D")
	backdrop.BackgroundTransparency = 1
	backdrop.BorderSizePixel = 0
	backdrop.Visible = false
	backdrop.Parent = gui

	local card = Cartoon.box(gui, UDim2.fromOffset(W, H), UDim2.fromScale(0.5, 0.5), C.paper, 14, 2.5)
	card.ClipsDescendants = true
	card.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = card
	Zones.onResize(function()
		placeResponsive(card, scale)
	end)

	local bar = Cartoon.headerBar(card, 44, 14)

	local headerTitle = Cartoon.text(bar, "운행 종료", 17, Color3.new(1, 1, 1))
	headerTitle.Position = UDim2.fromOffset(16, 0)
	headerTitle.Size = UDim2.fromOffset(160, 44)
	headerTitle.TextXAlignment = Enum.TextXAlignment.Left
	headerTitle.ZIndex = 2

	local dayPill, dayText = Cartoon.pill(bar, "0일 생존", C.sun, 13, 10)
	dayPill.AnchorPoint = Vector2.new(1, 0.5)
	dayPill.Position = UDim2.new(1, -12, 0.5, 0)
	dayPill.ZIndex = 2

	local word = Cartoon.text(card, "", 38, C.ink)
	word.Position = UDim2.fromOffset(18, 56)
	word.Size = UDim2.new(1, -36, 0, 44)
	word.TextXAlignment = Enum.TextXAlignment.Left

	local rule = Instance.new("Frame")
	rule.Position = UDim2.fromOffset(18, 106)
	rule.Size = UDim2.fromOffset(42, 4)
	rule.BackgroundColor3 = C.sun
	rule.BorderSizePixel = 0
	rule.Parent = card
	Cartoon.round(rule, 2)

	local scene = Cartoon.text(card, "", 16, C.header)
	scene.Position = UDim2.fromOffset(18, 116)
	scene.Size = UDim2.new(1, -36, 0, 36)
	scene.TextWrapped = true
	scene.LineHeight = 1.2
	scene.TextXAlignment = Enum.TextXAlignment.Left
	scene.TextYAlignment = Enum.TextYAlignment.Top

	local body = Cartoon.text(card, "", 15, C.muted)
	body.FontFace = Type.body
	body.Position = UDim2.fromOffset(18, 156)
	body.Size = UDim2.new(1, -36, 0, 88)
	body.TextWrapped = true
	body.LineHeight = 1.32
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top

	local footer = Instance.new("Frame")
	footer.Size = UDim2.new(1, 0, 0, 40)
	footer.Position = UDim2.new(0, 0, 1, -40)
	footer.BackgroundColor3 = C.paperDim
	footer.BorderSizePixel = 0
	footer.Parent = card
	Cartoon.round(footer, 14)
	local footerTop = Instance.new("Frame")
	footerTop.Size = UDim2.new(1, 0, 0, 14)
	footerTop.BackgroundColor3 = C.paperDim
	footerTop.BorderSizePixel = 0
	footerTop.Parent = footer

	local footText = Cartoon.text(footer, "잠시 후 로비로 돌아갑니다", 12, C.muted)
	footText.FontFace = Type.body
	footText.Position = UDim2.fromOffset(16, 7)
	footText.Size = UDim2.new(1, -32, 0, 15)
	footText.TextXAlignment = Enum.TextXAlignment.Left
	footText.ZIndex = 2

	local progTrack = Instance.new("Frame")
	progTrack.Position = UDim2.fromOffset(16, 27)
	progTrack.Size = UDim2.new(1, -32, 0, 6)
	progTrack.BackgroundColor3 = C.paper
	progTrack.BorderSizePixel = 0
	progTrack.ClipsDescendants = true
	progTrack.ZIndex = 2
	progTrack.Parent = footer
	Cartoon.round(progTrack, 3)

	local progFill = Instance.new("Frame")
	progFill.Size = UDim2.fromScale(1, 1)
	progFill.BackgroundColor3 = C.header
	progFill.BorderSizePixel = 0
	progFill.Parent = progTrack
	Cartoon.round(progFill, 3)

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "EndFade"
	cc.Parent = Lighting

	local function setHeaderColor(col: Color3)
		bar.BackgroundColor3 = col
		for _, child in bar:GetChildren() do
			if child:IsA("Frame") and child ~= dayPill then
				child.BackgroundColor3 = col
			end
		end
	end

	Remotes.get("Ending").OnClientEvent:Connect(function(id: string, day: number)
		local e = Story.endings[id]
		local accent = ACCENT[id] or C.sun
		local isSad = id == "Silence" or id == "Locked"
		Audio.play2D(if isSad then "EndSilence" else "EndGood", 0.78)

		setHeaderColor(if isSad then SAD_HEADER else C.header)
		headerTitle.Text = if id == "Locked"
			then "탈출 불가"
			elseif id == "Silence" then "생존 실패"
			else "운행 종료"
		word.Text = e and e.word or id
		word.TextColor3 = if isSad then C.red else C.ink
		rule.BackgroundColor3 = accent
		dayPill.BackgroundColor3 = accent
		dayText.Text = if id == "Locked" then ("%d일째 봉쇄"):format(day) else ("%d일 생존"):format(day)
		dayText.TextColor3 = Cartoon.contrastText(accent)
		scene.Text = Cartoon.lines(e and e.scene or "")
		scene.TextColor3 = if isSad then C.red else C.header
		body.Text = Cartoon.lines(e and e.text or "")

		placeResponsive(card, scale)
		backdrop.Visible = true
		backdrop.BackgroundTransparency = 1
		card.Visible = true
		progFill.Size = UDim2.fromScale(1, 1)

		TweenService:Create(cc, TweenInfo.new(0.8), {
			Brightness = if isSad then -0.45 else -0.35,
			Saturation = if isSad then -0.55 else 0,
		}):Play()
		TweenService:Create(backdrop, TweenInfo.new(0.6), { BackgroundTransparency = 0.25 }):Play()
		TweenService:Create(progFill, TweenInfo.new(RETURN_SECONDS, Enum.EasingStyle.Linear), {
			Size = UDim2.fromScale(0, 1),
		}):Play()
	end)

	Remotes.get("Phase").OnClientEvent:Connect(function(phase: string)
		if phase == "Lobby" then
			TweenService:Create(cc, TweenInfo.new(0.6), { Brightness = 0, Saturation = 0 }):Play()
			backdrop.Visible = false
			card.Visible = false
		end
	end)
end

return Ending
