--!strict
-- 카툰 UI 공통 부품: 굵기 위계 윤곽선, 평면 색, 대비 자동 글자, 말풍선, 인물 초상화.
-- 그라데이션/글로우/블러/이모지는 쓰지 않는다(tools/ui_lint.sh).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Audio = require(script.Parent.Parent.Senses.Audio)

local Cartoon = {}

Cartoon.color = {
	ink = Color3.fromHex("1B2024"),
	header = Color3.fromHex("26323B"),
	paper = Color3.fromHex("EEF3F5"),
	paperDim = Color3.fromHex("DCE4E9"),
	muted = Color3.fromHex("53626D"),
	sky = Color3.fromHex("6BBCE8"),
	dawn = Color3.fromHex("F29F63"),
	dusk = Color3.fromHex("8A62BF"),
	night = Color3.fromHex("2B3A6E"),
	sun = Color3.fromHex("F5C43D"),
	moon = Color3.fromHex("DDE6F2"),
	red = Color3.fromHex("D94836"),
	off = Color3.fromHex("7E8992"),
	green = Color3.fromHex("64AD3B"),
	air = Color3.fromHex("5DBCE0"),
	water = Color3.fromHex("3380D4"),
	power = Color3.fromHex("EBB826"),
	warmth = Color3.fromHex("EA7F30"),
	food = Color3.fromHex("78B83F"),
	smoke = Color3.fromHex("6D767D"),
}

-- 배경 밝기에 따라 잉크색 또는 흰색 글자를 고른다(어색한 검은 글자 테두리 방지).
function Cartoon.contrastText(bg: Color3): Color3
	local lum = 0.299 * bg.R + 0.587 * bg.G + 0.114 * bg.B
	return if lum > 0.62 then Cartoon.color.ink else Color3.new(1, 1, 1)
end

function Cartoon.round(inst: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = inst
end

function Cartoon.outline(inst: GuiObject, thick: number?, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Cartoon.color.ink
	s.Thickness = thick or 2.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

function Cartoon.box(
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	fill: Color3,
	radius: number?,
	thick: number?
): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = fill
	f.BorderSizePixel = 0
	f.Parent = parent
	if (radius or 10) > 0 then
		Cartoon.round(f, radius or 10)
	end
	if (thick or 2.5) > 0 then
		Cartoon.outline(f, thick or 2.5)
	end
	return f
end

-- 글자: 기본은 선명한 단색. 배경과 겹치는 큰 타이틀 등 필요한 곳만 stroked=true로 외곽선을 쓴다.
function Cartoon.text(
	parent: Instance,
	str: string,
	size: number,
	color: Color3?,
	stroked: boolean?
): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = Type.stencil
	t.TextSize = size
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeColor3 = Cartoon.color.ink
	t.TextStrokeTransparency = if stroked then 0 else 1
	t.Text = str
	t.Parent = parent
	return t
end

-- 작은 배지(역할 태그, 키캡, 긴급 표식 등).
function Cartoon.pill(
	parent: Instance,
	str: string,
	fill: Color3,
	textSize: number?,
	padX: number?
): (Frame, TextLabel)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(0, (textSize or 14) + 10)
	f.AutomaticSize = Enum.AutomaticSize.X
	f.BackgroundColor3 = fill
	f.BorderSizePixel = 0
	f.Parent = parent
	Cartoon.round(f, 6)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, padX or 8)
	p.PaddingRight = UDim.new(0, padX or 8)
	p.Parent = f
	local t = Cartoon.text(f, str, textSize or 14, Cartoon.contrastText(fill), false)
	t.Size = UDim2.fromOffset(0, (textSize or 14) + 10)
	t.AutomaticSize = Enum.AutomaticSize.X
	return f, t
end

-- 둥근 카드 상단에 모서리 삐져나옴 없이 딱 맞는 헤더 바를 만든다.
function Cartoon.headerBar(parent: Instance, height: number, radius: number, fill: Color3?, z: number?): Frame
	local col = fill or Cartoon.color.header
	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, 0, 0, height)
	bar.BackgroundColor3 = col
	bar.BorderSizePixel = 0
	if z then
		bar.ZIndex = z
	end
	bar.Parent = parent
	Cartoon.round(bar, radius)
	-- 아래쪽 두 모서리만 직각으로 메운다.
	local sq = Instance.new("Frame")
	sq.Position = UDim2.new(0, 0, 1, -radius)
	sq.Size = UDim2.new(1, 0, 0, radius)
	sq.BackgroundColor3 = col
	sq.BorderSizePixel = 0
	if z then
		sq.ZIndex = z
	end
	sq.Parent = bar
	return bar
end

-- 줄글은 문장마다 줄을 바꿔 보여 준다. 마침표·물음표·느낌표 뒤 공백을 줄바꿈으로 바꾼다.
function Cartoon.lines(str: string): string
	return (str:gsub("([%.%?!])[ \t]+", "%1\n"))
end

local function lighten(c: Color3): Color3
	return c:Lerp(Color3.new(1, 1, 1), 0.18)
end

-- 버튼: 배경 밝기에 맞는 대비 글자를 쓰고 호버·클릭에 반응한다.
function Cartoon.button(
	parent: Instance,
	text: string,
	fill: Color3,
	size: UDim2,
	pos: UDim2,
	onClick: () -> ()
): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = fill
	b.BorderSizePixel = 0
	b.Text = text
	b.FontFace = Type.stencil
	b.TextSize = 20
	b.TextColor3 = Cartoon.contrastText(fill)
	b.TextStrokeTransparency = 1
	b.Parent = parent
	b:SetAttribute("Fill", fill)
	Cartoon.round(b, 10)
	Cartoon.outline(b, 2)
	local scale = Instance.new("UIScale")
	scale.Parent = b
	local function target(): Color3
		if b:GetAttribute("Off") == true then
			return Cartoon.color.off
		end
		return b:GetAttribute("Fill") :: Color3
	end
	b.MouseEnter:Connect(function()
		if b:GetAttribute("Off") ~= true and b:GetAttribute("Locked") ~= true then
			TweenService:Create(b, TweenInfo.new(0.1), { BackgroundColor3 = lighten(target()) }):Play()
		end
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.1), { BackgroundColor3 = target() }):Play()
		TweenService:Create(scale, TweenInfo.new(0.08), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		if b:GetAttribute("Off") ~= true and b:GetAttribute("Locked") ~= true then
			TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.96 }):Play()
		end
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.08), { Scale = 1 }):Play()
	end)
	b.Activated:Connect(function()
		if b:GetAttribute("Off") == true or b:GetAttribute("Locked") == true then
			return
		end
		Audio.play2D("Click", 0.5)
		onClick()
	end)
	return b
end

function Cartoon.setButton(b: TextButton, fill: Color3?, off: boolean?)
	if fill then
		b:SetAttribute("Fill", fill)
	end
	b:SetAttribute("Off", off == true)
	local bg = if off == true then Cartoon.color.off else b:GetAttribute("Fill") :: Color3
	b.BackgroundColor3 = bg
	b.TextColor3 = Cartoon.contrastText(bg)
end

-- 말풍선: 꼬리가 오른쪽(얼굴 눈높이)을 가리킨다. 반환한 본문 Frame 안에 글자를 넣는다.
function Cartoon.bubble(parent: Instance, fill: Color3): (Frame, Frame)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(0, 0)
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.Parent = parent
	local room = Instance.new("UIPadding")
	room.PaddingRight = UDim.new(0, 7)
	room.Parent = holder
	local tail = Instance.new("Frame")
	tail.Size = UDim2.fromOffset(12, 12)
	tail.Position = UDim2.new(1, -6, 0, 22)
	tail.Rotation = 45
	tail.BackgroundColor3 = fill
	tail.BorderSizePixel = 0
	tail.ZIndex = 1
	tail.Parent = holder
	Cartoon.outline(tail, 2)
	local body = Instance.new("Frame")
	body.Position = UDim2.fromOffset(0, 0)
	body.Size = UDim2.fromOffset(0, 0)
	body.AutomaticSize = Enum.AutomaticSize.XY
	body.BackgroundColor3 = fill
	body.BorderSizePixel = 0
	body.ZIndex = 2
	body.Parent = holder
	Cartoon.round(body, 12)
	Cartoon.outline(body, 2)
	return holder, body
end

local function dot(parent: Instance, x: number, y: number, d: number, color: Color3, stroke: boolean?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromOffset(d, d)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	Cartoon.round(f, d)
	if stroke then
		Cartoon.outline(f, 2)
	end
	return f
end

local function rect(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	radius: number?,
	rot: number?,
	stroke: boolean?
): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = rot or 0
	f.Parent = parent
	if radius and radius > 0 then
		Cartoon.round(f, radius)
	end
	if stroke then
		Cartoon.outline(f, 2)
	end
	return f
end

local FACES: { [string]: { skin: Color3, hair: Color3, bg: Color3, extra: string } } = {
	seoa = {
		skin = Color3.fromHex("F2CBA7"),
		hair = Color3.fromHex("2B3752"),
		bg = Color3.fromHex("6BBCE8"),
		extra = "headset",
	},
	doyun = {
		skin = Color3.fromHex("E6B68A"),
		hair = Color3.fromHex("5B3A24"),
		bg = Color3.fromHex("E8B87D"),
		extra = "cap",
	},
	bami = {
		skin = Color3.fromHex("2A2E36"),
		hair = Color3.fromHex("2A2E36"),
		bg = Color3.fromHex("8AB9A8"),
		extra = "cat",
	},
}

-- 도형만으로 그린 초상화. 서아(헤드셋), 도윤이(작업모), 밤이(뾰족 귀 고양이).
function Cartoon.face(parent: Instance, who: string, d: number): Frame
	local spec = FACES[who] or FACES.seoa
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(d, d)
	f.BackgroundColor3 = spec.bg
	f.BorderSizePixel = 0
	f.ClipsDescendants = true
	f.Parent = parent
	Cartoon.round(f, d)
	Cartoon.outline(f, 2.5)
	if spec.extra == "cat" then
		-- 뾰족한 고양이 귀 (회전 사각형 + 작은 모서리 반경 단독 적용)
		local earPink = Color3.fromHex("7E5860")
		for _, x in { 0.25, 0.75 } do
			local rot = if x < 0.5 then 34 else -34
			rect(f, x, 0.27, d * 0.24, d * 0.24, spec.skin, 3, rot, true)
			rect(f, x, 0.29, d * 0.12, d * 0.12, earPink, 2, rot, false)
		end
		-- 고양이 얼굴(약간 넓은 타원 느낌)
		rect(f, 0.5, 0.6, d * 0.72, d * 0.64, spec.skin, math.floor(d * 0.32), 0, true)
		-- 노란 고양이 눈 + 세로 동공
		dot(f, 0.36, 0.54, d * 0.15, Cartoon.color.sun)
		dot(f, 0.64, 0.54, d * 0.15, Cartoon.color.sun)
		rect(f, 0.36, 0.54, math.max(2, d * 0.045), d * 0.11, Cartoon.color.ink, 2)
		rect(f, 0.64, 0.54, math.max(2, d * 0.045), d * 0.11, Cartoon.color.ink, 2)
		-- 작은 분홍 코와 양옆 수염
		rect(f, 0.5, 0.66, d * 0.09, d * 0.06, Color3.fromHex("E69A9C"), 3)
		for _, side in { -1, 1 } do
			rect(f, 0.5 + side * 0.3, 0.65, d * 0.18, math.max(2, d * 0.03), Cartoon.color.paper, 1, side * -6)
			rect(f, 0.5 + side * 0.3, 0.73, d * 0.16, math.max(2, d * 0.03), Cartoon.color.paper, 1, side * 8)
		end
		return f
	end

	-- 사람 얼굴
	dot(f, 0.5, 0.58, d * 0.72, spec.skin, true)
	-- 머리카락
	rect(f, 0.5, 0.24, d * 0.74, d * 0.28, spec.hair, math.floor(d * 0.2), 0, false)
	-- 눈
	dot(f, 0.37, 0.57, d * 0.085, Cartoon.color.ink)
	dot(f, 0.63, 0.57, d * 0.085, Cartoon.color.ink)
	-- 입
	rect(f, 0.5, 0.74, d * 0.16, math.max(2, d * 0.045), Cartoon.color.ink, 4)

	if spec.extra == "headset" then
		-- 서아: 관측소 헤드셋
		rect(f, 0.5, 0.17, d * 0.78, math.max(4, d * 0.09), Cartoon.color.sun, 6, 0, true)
		dot(f, 0.13, 0.57, d * 0.18, Cartoon.color.sun, true)
		dot(f, 0.87, 0.57, d * 0.18, Cartoon.color.sun, true)
	else
		-- 도윤이: 빨간 작업모 챙
		rect(f, 0.5, 0.26, d * 0.86, math.max(5, d * 0.1), Cartoon.color.red, 5, 0, true)
	end
	return f
end

return Cartoon
