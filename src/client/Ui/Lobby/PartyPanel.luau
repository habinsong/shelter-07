--!strict
-- 로비 오른쪽 패널: 파티원 목록, 방장 설정(방식, 인원, 난이도, 기간), 준비/시작.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Balance = require(ReplicatedStorage.Shared.Config.Balance)
local Look = require(ReplicatedStorage.Shared.Config.Look)
local Fitting = require(script.Parent.Fitting)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Cartoon = require(script.Parent.Parent.Cartoon)
local Audio = require(script.Parent.Parent.Parent.Senses.Audio)
local PartyState = require(script.Parent.PartyState)
local Root = require(script.Parent.Parent.Root)
local Zones = require(script.Parent.Parent.Zones)
local C = Cartoon.color

local PartyPanel = {}

local WIDTH = 372
local SPEC_NAME = { Fix = "정비", Cook = "요리", Comms = "통신", Care = "돌봄" }
local ORDER = { "Easy", "Normal", "Hard" }

local function send(kind: string, arg: any?)
	Remotes.get("LobbyAction"):FireServer(kind, arg)
end

local function label(parent: Instance, text: string, size: number, color: Color3, y: number, h: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(16, y)
	t.Size = UDim2.new(1, -32, 0, h)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextWrapped = true
	t.FontFace = Type.stencil
	t.TextSize = size
	t.TextColor3 = color
	t.Text = text
	t.Parent = parent
	return t
end

local function segmented(
	parent: Instance,
	y: number,
	name: string,
	options: { { text: string, value: any } },
	current: any,
	enabled: boolean,
	onPick: (v: any) -> ()
)
	label(parent, name, 15, C.ink, y, 20)
	local gap = 8
	local w = (WIDTH - 32 - gap * (#options - 1)) / #options
	for i, o in options do
		local selected = o.value == current
		local b = Cartoon.button(
			parent,
			o.text,
			if selected then C.sun else C.paper,
			UDim2.fromOffset(w, 34),
			UDim2.fromOffset(16 + (i - 1) * (w + gap), y + 22),
			function()
				onPick(o.value)
			end
		)
		b.TextSize = 16
		if not enabled then
			b:SetAttribute("Locked", true)
		end
	end
end

local function memberRow(parent: Instance, y: number, m: PartyState.Member?)
	local fill = if m then C.paper else C.paperDim
	local row = Cartoon.box(parent, UDim2.fromOffset(WIDTH - 32, 46), UDim2.fromOffset(16, y), fill, 10, if m then 2 else 1.5)
	if not m then
		local t = Cartoon.text(row, "빈 자리", 15, C.muted)
		t.FontFace = Type.body
		t.Size = UDim2.fromScale(1, 1)
		return
	end
	local who = Players:GetPlayerByUserId(m.id)
	local head = Cartoon.box(row, UDim2.fromOffset(40, 40), UDim2.fromOffset(5, 3), C.paperDim, 20, 0)
	local portrait = Fitting.view(head, "Head", -0.13)
	portrait.show(Look.read(who))

	local name = Cartoon.text(row, m.name, 16, C.ink)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Position = UDim2.fromOffset(50, 4)
	name.Size = UDim2.fromOffset(180, 20)

	local spec = Cartoon.text(row, if m.spec then (SPEC_NAME[m.spec] or "") .. " 특기" else "기후 운동가", 13, C.muted)
	spec.FontFace = Type.body
	spec.TextXAlignment = Enum.TextXAlignment.Left
	spec.Position = UDim2.fromOffset(50, 24)
	spec.Size = UDim2.fromOffset(180, 16)

	local text, color = "대기", C.paperDim
	if m.host then
		text, color = "방장", C.sun
	elseif m.ready then
		text, color = "준비", C.green
	end
	local badge = Cartoon.pill(row, text, color, 13, 10)
	badge.AnchorPoint = Vector2.new(1, 0.5)
	badge.Position = UDim2.new(1, -10, 0.5, 0)
end

function PartyPanel.build(parent: Instance, openWardrobe: () -> (), onLeave: () -> ()): (Frame, () -> ())
	local panel = Cartoon.box(parent, UDim2.fromOffset(WIDTH, 560), UDim2.new(1, -14, 0, 12), C.paper, 14, 2.5)
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.ClipsDescendants = true
	panel.Name = "Party"
	panel.Visible = false
	local fitPanel = Zones.fitBox(panel, WIDTH, 560, 24, 20, true)
	Zones.onResize(function(vp)
		local top = Zones.topInset() + 10
		if vp.X < 520 then
			panel.AnchorPoint = Vector2.new(0.5, 0)
			panel.Position = UDim2.new(0.5, 0, 0, top)
		else
			panel.AnchorPoint = Vector2.new(1, 0)
			panel.Position = UDim2.new(1, -14, 0, top)
		end
	end)

	local body = Instance.new("Frame")
	body.BackgroundTransparency = 1
	body.Size = UDim2.fromScale(1, 1)
	body.Parent = panel

	local function redraw()
		body:ClearAllChildren()
		local party = PartyState.get()
		if not party then
			return
		end
		local me = Root.me()
		local isHost = me:GetAttribute("IsHost") == true
		local multi = party.mode == "Multi"

		local bar = Cartoon.headerBar(body, 46, 14)

		local head = Cartoon.text(bar, if multi then "멀티 대피소" else "개인 대피소", 20, Color3.new(1, 1, 1))
		head.Position = UDim2.fromOffset(16, 0)
		head.Size = UDim2.fromOffset(210, 46)
		head.TextXAlignment = Enum.TextXAlignment.Left
		head.ZIndex = 2

		local slots = if multi then party.max else 1
		local countPill = Cartoon.pill(bar, ("%d / %d명"):format(#party.members, slots), C.sun, 13, 9)
		countPill.AnchorPoint = Vector2.new(1, 0.5)
		countPill.Position = UDim2.new(1, -14, 0.5, 0)
		countPill.ZIndex = 2

		local y = 58
		for i = 1, slots do
			memberRow(body, y, party.members[i])
			y += 54
		end

		local div = Instance.new("Frame")
		div.BackgroundColor3 = C.paperDim
		div.BorderSizePixel = 0
		div.Position = UDim2.fromOffset(16, y + 2)
		div.Size = UDim2.fromOffset(WIDTH - 32, 2)
		div.Parent = body
		y += 14

		if #party.members == 1 and isHost then
			segmented(
				body,
				y,
				"방식",
				{ { text = "싱글", value = "Single" }, { text = "멀티", value = "Multi" } },
				party.mode,
				true,
				function(v)
					send("mode", v)
				end
			)
			y += 64
		end
		if multi then
			segmented(
				body,
				y,
				"인원",
				{ { text = "2명", value = 2 }, { text = "3명", value = 3 }, { text = "4명", value = 4 } },
				party.max,
				isHost,
				function(v)
					send("max", v)
				end
			)
			y += 64
		end
		local diffs = {}
		for _, k in ORDER do
			table.insert(diffs, { text = Balance.Difficulty[k].label, value = k })
		end
		segmented(body, y, "난이도", diffs, party.difficulty, isHost, function(v)
			send("difficulty", v)
		end)
		y += 64
		segmented(
			body,
			y,
			"기간",
			{
				{ text = Balance.ShortDays .. "일", value = Balance.ShortDays },
				{ text = Balance.FullDays .. "일", value = Balance.FullDays },
			},
			party.days,
			isHost,
			function(v)
				send("days", v)
			end
		)
		y += 68

		-- 하단 버튼 3개: 16 + 84 + 8 + 84 + 8 + 156 = 356 (우측 여백 16, 겹침 없음)
		Cartoon.button(body, "옷장", C.dusk, UDim2.fromOffset(84, 42), UDim2.fromOffset(16, y), openWardrobe).TextSize =
			16
		Cartoon.button(body, "나가기", C.off, UDim2.fromOffset(84, 42), UDim2.fromOffset(108, y), onLeave).TextSize = 16
		local mine
		for _, m in party.members do
			if m.id == Root.userId() then
				mine = m
			end
		end
		local main
		if isHost then
			main = Cartoon.button(
				body,
				"시작",
				C.green,
				UDim2.fromOffset(156, 42),
				UDim2.fromOffset(200, y),
				function()
					Audio.play2D("Start", 0.6)
					send("start")
				end
			)
			Cartoon.setButton(main, nil, not party.canStart)
			if party.canStart then
				-- "시작"만 굵게, 출발할 수 있다는 표시는 같은 버튼 안에 보통 굵기로 붙인다.
				main.FontFace = Type.body
				main.RichText = true
				main.Text = '<b>시작</b><font size="15">(출발 가능)</font>'
			end
		else
			local isReady = mine ~= nil and mine.ready
			main = Cartoon.button(
				body,
				if isReady then "준비 취소" else "준비",
				if isReady then C.warmth else C.green,
				UDim2.fromOffset(156, 42),
				UDim2.fromOffset(200, y),
				function()
					Audio.play2D("Ready", 0.6)
					send("ready")
				end
			)
		end
		main.TextSize = 20
		y += 48
		-- 출발할 수 있으면 버튼이 이미 알려 주므로 아래 안내 줄은 두지 않는다.
		local hint: string? = nil
		if isHost and not party.canStart then
			hint = if multi and #party.members < 2 then "함께할 팀원 대기" else "모든 팀원이 준비되면 출발"
		elseif not isHost then
			hint = if mine and mine.ready then "방장의 출발 대기" else "준비를 눌러 출발 대기"
		end
		if hint then
			label(body, hint, 13, C.muted, y, 20).FontFace = Type.body
		end
		local totalH = y + if hint then 32 else 10
		panel.Size = UDim2.fromOffset(WIDTH, totalH)
		fitPanel(WIDTH, totalH)
	end

	PartyState.onChange(redraw)
	for _, a in { "IsHost", "LookSkin", "LookFace", "LookHair", "LookHairColor" } do
		Root.me():GetAttributeChangedSignal(a):Connect(redraw)
	end
	return panel, redraw
end

return PartyPanel
