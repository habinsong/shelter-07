--!strict
-- 옷장: 탭 4개(외형, 머리, 옷, 특기). 탭별 내용 높이에 맞춰 패널 높이를 조절해 빈 공간을 없앤다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Look = require(ReplicatedStorage.Shared.Config.Look)
local FaceDraw = require(ReplicatedStorage.Shared.Util.FaceDraw)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Cartoon = require(script.Parent.Parent.Cartoon)
local Root = require(script.Parent.Parent.Root)
local Zones = require(script.Parent.Parent.Zones)
local C = Cartoon.color

local Wardrobe = {}

local WIDTH = 372
local CONTENT_Y = 286
local SPECS = {
	{ key = "Fix", name = "정비", note = "환기 필터와 수동 발전 +15%, 펌프 +10%" },
	{ key = "Cook", name = "요리", note = "요리와 함께 먹기 회복 +15%" },
	{ key = "Comms", name = "통신", note = "라디오 판정 구간 1.5배, 성공 시 전원 평온 +8" },
	{ key = "Care", name = "돌봄", note = "차 회복 +15%, 동료 일으키기 속도와 회복 증가" },
}
local TABS = { "외형", "머리", "옷", "특기" }
local ALL_FIELDS = {
	"LookSkin",
	"LookShirt",
	"LookPants",
	"LookFace",
	"LookHair",
	"LookHairColor",
	"LookTop",
	"LookBottom",
	"Specialty",
}

local function send(field: string, index: number)
	Remotes.get("LobbyAction"):FireServer("look", { field = field, index = index })
end

local function caption(parent: Instance, text: string, y: number)
	local t = Cartoon.text(parent, text, 15, C.ink)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position = UDim2.fromOffset(16, y)
	t.Size = UDim2.fromOffset(220, 20)
end

local function part(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, radius: number): Frame
	return Cartoon.box(parent, UDim2.fromOffset(w, h), UDim2.fromOffset(x, y), color, radius, 2.5)
end

local function attr(field: string, count: number): number
	local v = Root.me():GetAttribute(field)
	return if typeof(v) == "number" and v >= 1 and v <= count then v else 1
end

local function drawPreview(stage: Frame)
	stage:ClearAllChildren()
	local skin = Look.skins[attr("LookSkin", #Look.skins)]
	local shirt = Look.shirts[attr("LookShirt", #Look.shirts)]
	local pants = Look.pants[attr("LookPants", #Look.pants)]
	local hairColor = Look.hairColors[attr("LookHairColor", #Look.hairColors)]
	local hairIdx, topIdx, botIdx =
		attr("LookHair", #Look.hairs), attr("LookTop", #Look.tops), attr("LookBottom", #Look.bottoms)
	local top, bottom = Look.tops[topIdx], Look.bottoms[botIdx]

	if topIdx == 3 then
		part(stage, 34, 48, 72, 36, shirt, 24)
	end
	local upper = if bottom.legs == "none" then skin else pants
	local lower = if bottom.legs == "long" then pants else skin
	part(stage, 36, 112, 30, 28, upper, 8)
	part(stage, 74, 112, 30, 28, upper, 8)
	part(stage, 36, 138, 30, 30, lower, 8)
	part(stage, 74, 138, 30, 30, lower, 8)
	if bottom.legs == "none" then
		part(stage, 24, 106, 92, 40, pants, 14)
	end
	local sleeve = if top.sleeves == "long" then shirt else skin
	part(stage, 6, 66, 24, 28, shirt, 10)
	part(stage, 110, 66, 24, 28, shirt, 10)
	part(stage, 6, 92, 24, 30, sleeve, 10)
	part(stage, 110, 92, 24, 30, sleeve, 10)
	part(stage, 30, 62, 80, 58, shirt, 12)
	if topIdx == 3 then
		part(stage, 44, 98, 52, 18, shirt:Lerp(Color3.new(0, 0, 0), 0.15), 6)
	elseif topIdx == 4 then
		part(stage, 67, 66, 6, 54, C.paper, 3)
		part(stage, 38, 58, 26, 12, shirt:Lerp(Color3.new(0, 0, 0), 0.15), 4)
		part(stage, 76, 58, 26, 12, shirt:Lerp(Color3.new(0, 0, 0), 0.15), 4)
	end
	local head = part(stage, 40, 0, 60, 60, skin, 60)
	local faceBox = Instance.new("Frame")
	faceBox.BackgroundTransparency = 1
	faceBox.Size = UDim2.fromScale(1, 1)
	faceBox.Parent = head
	FaceDraw.build(faceBox, attr("LookFace", #Look.faces), 3)
	if hairIdx == 6 then
		part(stage, 38, -8, 64, 26, hairColor, 18)
		part(stage, 30, 14, 56, 8, hairColor:Lerp(Color3.new(0, 0, 0), 0.3), 4)
	elseif hairIdx >= 2 then
		part(stage, 38, -8, 64, 26, hairColor, 18)
		if hairIdx == 3 then
			part(stage, 34, 8, 12, 72, hairColor, 6)
			part(stage, 94, 8, 12, 72, hairColor, 6)
		elseif hairIdx == 4 then
			part(stage, 100, 4, 24, 24, hairColor, 24)
		elseif hairIdx == 5 then
			part(stage, 58, -22, 26, 26, hairColor, 26)
		end
	end
end

local function swatches(
	parent: Instance,
	y: number,
	field: string,
	colors: { Color3 },
	size: number,
	redraw: { () -> () }
)
	local me = Root.me()
	local gap = 10
	for i, col in colors do
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = false
		b.BackgroundColor3 = col
		b.BorderSizePixel = 0
		b.Position = UDim2.fromOffset(16 + (i - 1) * (size + gap), y)
		b.Size = UDim2.fromOffset(size, size)
		b.Parent = parent
		Cartoon.round(b, size)
		local stroke = Cartoon.outline(b, 2)
		b.Activated:Connect(function()
			send(field, i)
		end)
		table.insert(redraw, function()
			local on = me:GetAttribute(field) == i
			stroke.Color = if on then C.sun else C.ink
			stroke.Thickness = if on then 4 else 2
		end)
	end
end

local function choices(
	parent: Instance,
	y: number,
	field: string,
	names: { string },
	perRow: number,
	redraw: { () -> () }
): number
	local me = Root.me()
	local gap = 8
	local w = (WIDTH - 32 - gap * (perRow - 1)) / perRow
	local buttons: { TextButton } = {}
	for i, name in names do
		local row, col = (i - 1) // perRow, (i - 1) % perRow
		local b = Cartoon.button(
			parent,
			name,
			C.paper,
			UDim2.fromOffset(w, 34),
			UDim2.fromOffset(16 + col * (w + gap), y + row * 40),
			function()
				send(field, i)
			end
		)
		b.TextSize = 15
		buttons[i] = b
	end
	table.insert(redraw, function()
		local cur = me:GetAttribute(field)
		for i, b in buttons do
			local on = cur == i
			Cartoon.setButton(b, if on then C.sun else C.paper, false)
		end
	end)
	return y + ((#names - 1) // perRow + 1) * 40
end

function Wardrobe.build(parent: Instance, onClose: () -> ()): Frame
	local me = Root.me()
	local panel = Cartoon.box(parent, UDim2.fromOffset(WIDTH, 470), UDim2.fromOffset(14, 12), C.paper, 14, 2.5)
	panel.ClipsDescendants = true
	panel.Name = "Wardrobe"
	panel.Visible = false
	local fitPanel = Zones.fitBox(panel, WIDTH, 470, 24, 20, true)
	Zones.onResize(function(vp)
		local top = Zones.topInset() + 10
		if vp.X < 520 then
			panel.AnchorPoint = Vector2.new(0.5, 0)
			panel.Position = UDim2.new(0.5, 0, 0, top)
		else
			panel.AnchorPoint = Vector2.new(0, 0)
			panel.Position = UDim2.fromOffset(14, top)
		end
	end)

	local bar = Cartoon.headerBar(panel, 46, 14)

	local title = Cartoon.text(bar, "옷장", 20, Color3.new(1, 1, 1))
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(16, 0)
	title.Size = UDim2.fromOffset(150, 46)
	title.ZIndex = 2

	local close =
		Cartoon.button(bar, "닫기", C.off, UDim2.fromOffset(68, 28), UDim2.fromOffset(WIDTH - 82, 9), onClose)
	close.TextSize = 14
	close.ZIndex = 2

	local stageBg = Cartoon.box(panel, UDim2.fromOffset(WIDTH - 32, 174), UDim2.fromOffset(16, 56), C.paperDim, 12, 0)
	local stage = Instance.new("Frame")
	stage.BackgroundTransparency = 1
	stage.Position = UDim2.fromOffset((WIDTH - 32 - 140) // 2, 4)
	stage.Size = UDim2.fromOffset(140, 170)
	stage.Parent = stageBg

	local redraw: { () -> () } = {}
	table.insert(redraw, function()
		drawPreview(stage)
	end)

	local pages: { Frame } = {}
	local tabHeights = { 164, 176, 280, 136 }
	for i = 1, #TABS do
		local page = Instance.new("Frame")
		page.BackgroundTransparency = 1
		page.Position = UDim2.fromOffset(0, CONTENT_Y)
		page.Size = UDim2.new(1, 0, 0, tabHeights[i])
		page.Visible = i == 1
		page.Parent = panel
		pages[i] = page
	end

	local tabButtons: { TextButton } = {}
	local function showTab(i: number)
		for k, page in pages do
			page.Visible = k == i
			Cartoon.setButton(tabButtons[k], if k == i then C.sun else C.paper, false)
		end
		local totalH = CONTENT_Y + tabHeights[i] + 16
		panel.Size = UDim2.fromOffset(WIDTH, totalH)
		fitPanel(WIDTH, totalH)
	end

	local tabW = (WIDTH - 32 - 8 * (#TABS - 1)) / #TABS
	for i, name in TABS do
		tabButtons[i] = Cartoon.button(
			panel,
			name,
			C.paper,
			UDim2.fromOffset(tabW, 34),
			UDim2.fromOffset(16 + (i - 1) * (tabW + 8), 240),
			function()
				showTab(i)
			end
		)
		tabButtons[i].TextSize = 16
	end

	-- 1 외형
	caption(pages[1], "피부", 0)
	swatches(pages[1], 26, "LookSkin", Look.skins, 34, redraw)
	caption(pages[1], "얼굴", 74)
	for i = 1, #Look.faces do
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = false
		b.BackgroundColor3 = Look.skins[1]
		b.BorderSizePixel = 0
		b.Position = UDim2.fromOffset(16 + (i - 1) * 58, 100)
		b.Size = UDim2.fromOffset(46, 46)
		b.Parent = pages[1]
		Cartoon.round(b, 46)
		local stroke = Cartoon.outline(b, 2)
		local box = Instance.new("Frame")
		box.BackgroundTransparency = 1
		box.Size = UDim2.fromScale(1, 1)
		box.Parent = b
		FaceDraw.build(box, i, 2)
		b.Activated:Connect(function()
			send("LookFace", i)
		end)
		table.insert(redraw, function()
			local on = me:GetAttribute("LookFace") == i
			stroke.Color = if on then C.sun else C.ink
			stroke.Thickness = if on then 4 else 2
		end)
	end

	-- 2 머리
	caption(pages[2], "머리 모양", 0)
	local names = {}
	for _, h in Look.hairs do
		table.insert(names, h.name)
	end
	local y = choices(pages[2], 24, "LookHair", names, 3, redraw)
	caption(pages[2], "머리 색", y + 8)
	swatches(pages[2], y + 32, "LookHairColor", Look.hairColors, 34, redraw)

	-- 3 옷
	caption(pages[3], "상의", 0)
	names = {}
	for _, t in Look.tops do
		table.insert(names, t.name)
	end
	y = choices(pages[3], 24, "LookTop", names, 4, redraw)
	caption(pages[3], "상의 색", y + 4)
	swatches(pages[3], y + 28, "LookShirt", Look.shirts, 32, redraw)
	caption(pages[3], "하의", y + 70)
	names = {}
	for _, b in Look.bottoms do
		table.insert(names, b.name)
	end
	local y2 = choices(pages[3], y + 94, "LookBottom", names, 3, redraw)
	caption(pages[3], "하의 색", y2 + 4)
	swatches(pages[3], y2 + 28, "LookPants", Look.pants, 32, redraw)

	-- 4 특기
	caption(pages[4], "특기 선택", 0)
	local note = Cartoon.text(pages[4], "", 14, C.muted)
	note.FontFace = Type.body
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.TextWrapped = true
	note.Position = UDim2.fromOffset(16, 78)
	note.Size = UDim2.fromOffset(WIDTH - 32, 44)
	local specButtons: { [string]: TextButton } = {}
	local specW = (WIDTH - 32 - 8 * (#SPECS - 1)) / #SPECS
	for i, s in SPECS do
		specButtons[s.key] = Cartoon.button(
			pages[4],
			s.name,
			C.paper,
			UDim2.fromOffset(specW, 38),
			UDim2.fromOffset(16 + (i - 1) * (specW + 8), 26),
			function()
				Remotes.get("LobbyAction"):FireServer("specialty", s.key)
			end
		)
		specButtons[s.key].TextSize = 16
	end
	table.insert(redraw, function()
		local cur = me:GetAttribute("Specialty")
		note.Text = if cur == nil then "기후 운동가" else ""
		for _, s in SPECS do
			local on = cur == s.key
			Cartoon.setButton(specButtons[s.key], if on then C.sun else C.paper, false)
			if on then
				note.Text = s.note
			end
		end
	end)

	showTab(1)
	local function all()
		for _, f in redraw do
			f()
		end
	end
	for _, a in ALL_FIELDS do
		me:GetAttributeChangedSignal(a):Connect(all)
	end
	all()
	return panel
end

return Wardrobe
