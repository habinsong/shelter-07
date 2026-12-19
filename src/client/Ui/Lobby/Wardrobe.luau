--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Input = game:GetService("UserInputService")
local Look = require(ReplicatedStorage.Shared.Config.Look)
local Wear = require(ReplicatedStorage.Shared.Util.Wear)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Cartoon = require(script.Parent.Parent.Cartoon)
local Root = require(script.Parent.Parent.Root)
local Zones = require(script.Parent.Parent.Zones)
local Fitting = require(script.Parent.Fitting)
local Wardrobe = {}
local hex = Color3.fromHex
local steel, recess, trim = hex("39444B"), hex("253137"), hex("7B8791")
local white, lime, ink = hex("E6EEF2"), hex("B8D432"), hex("182125")
local offset = UDim2.fromOffset
local W = 416
local tabs = { "외형", "머리", "상의", "하의", "특기" }
local fields = { "LookFace", "LookHair", "LookTop", "LookBottom", "Specialty" }
local dyes = { "LookSkin", "LookHairColor", "LookShirt", "LookPants" }
local colors = { Look.skins, Look.hairColors, Look.shirts, Look.pants }
local sections = { "Head", "Head", "Chest", "Hip" }
local specialties = {
	{ key = "Fix", name = "정비", note = "환기 필터와 수동 발전 +15%, 펌프 +10%" },
	{ key = "Cook", name = "요리", note = "요리와 함께 먹기 회복 +15%" },
	{ key = "Comms", name = "통신", note = "라디오 판정 구간 1.5배, 성공 시 전원 평온 +8" },
	{ key = "Care", name = "돌봄", note = "차 회복 +15%, 동료 일으키기 속도와 회복 증가" },
}
local function panel(parent: Instance, x: number, y: number, w: number, h: number, c: Color3): Frame
	return Cartoon.box(parent, offset(w, h), offset(x, y), c, 0, 0)
end
local function label(parent: GuiObject, str: string, size: number): TextLabel
	local t = Cartoon.text(parent, str, size, white)
	t.Size = UDim2.fromScale(1, 1)
	return t
end
local function key(parent: Instance, str: string, x: number, y: number, w: number, h: number, fn: () -> ()): TextButton
	local b = Cartoon.button(parent, str, recess, offset(w, h), offset(x, y), fn)
	b.Name = str
	b.TextSize = 18
	b.UICorner.CornerRadius = UDim.new(0, 3)
	b.UIStroke.Thickness = 1
	b.TextColor3 = white
	return b
end

function Wardrobe.build(parent: Instance, onClose: () -> ()): Frame
	local me = Root.me()
	local shell = panel(parent, 0, 0, 738, 460, steel)
	shell.Name = "Wardrobe"
	shell.Visible = false
	shell.AnchorPoint = Vector2.new(0.5, 0.5)
	Cartoon.outline(shell, 3, ink)
	local scale = Instance.new("UIScale")
	scale.Parent = shell
	local header = panel(shell, 0, 0, 0, 52, ink)
	header.Size = UDim2.new(1, 0, 0, 52)
	local title = label(header, "옷장", 24)
	title.Position = offset(20, 0)
	title.Size = offset(84, 52)
	title.TextXAlignment = Enum.TextXAlignment.Left
	for i = 0, 2 do
		panel(header, 100, 16 + i * 8, 48, 4, steel)
	end
	local close = key(header, "닫기", 0, 6, 82, 40, onClose)
	close.Position = UDim2.new(1, -90, 0, 6)
	close.BackgroundColor3 = steel
	close:SetAttribute("Fill", steel)
	local rack = panel(shell, 309, 52, W, 406, steel)
	local mirror = panel(shell, 12, 64, 288, 384, hex("82989D"))
	mirror.ClipsDescendants = true
	Cartoon.outline(mirror, 2, ink)
	local floor = panel(mirror, 0, 0, 0, 0, hex("657B80"))
	floor.Position = UDim2.fromScale(0, 0.79)
	floor.Size = UDim2.fromScale(1, 0.21)
	for _, edge in { 0, 1 } do
		for i = 1, 13 do
			local w = if i % 3 == 1 then 16 else 8
			local mark = panel(mirror, 0, 0, w, 2, steel)
			mark.Position = UDim2.new(edge, if edge == 0 then 0 else -w, i * 0.057, 0)
		end
	end
	local stage = Fitting.view(mirror, nil, -0.23)
	stage.viewport.Size = UDim2.new(1, 0, 1, -46)
	stage.viewport.Active = true
	local yaw, zoom = -0.23, false
	local tab = 1
	local function turn(delta: number)
		yaw += delta
		stage.aim(yaw, if zoom then (sections[tab] or "Head") else "Full")
	end
	local prev = key(mirror, "<", 0, 0, 54, 38, function()
		turn(-math.pi / 4)
	end)
	local nextView = key(mirror, ">", 0, 0, 54, 38, function()
		turn(math.pi / 4)
	end)
	prev.Position = UDim2.new(0.5, -109, 1, -44)
	nextView.Position = UDim2.new(0.5, 55, 1, -44)
	local focus: TextButton
	focus = key(mirror, "확대", 0, 0, 94, 38, function()
		zoom = not zoom
		focus.Text = if zoom then "전신" else "확대"
		turn(0)
	end)
	focus.Position = UDim2.new(0.5, -47, 1, -44)
	local drag: InputObject? = nil
	local lastX = 0
	stage.viewport.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			drag = io
			lastX = io.Position.X
		end
	end)
	local connections: { RBXScriptConnection } = {}
	local function track(c: RBXScriptConnection)
		table.insert(connections, c)
	end
	track(Input.InputChanged:Connect(function(io)
		if not drag then
			return
		end
		if
			drag == io
			or (
				drag.UserInputType == Enum.UserInputType.MouseButton1
				and io.UserInputType == Enum.UserInputType.MouseMovement
			)
		then
			turn((io.Position.X - lastX) * math.pi * 2 / math.max(1, mirror.AbsoluteSize.X))
			lastX = io.Position.X
		end
	end))
	track(Input.InputEnded:Connect(function(io)
		if drag == io then
			drag = nil
		end
	end))
	local nav: { TextButton } = {}
	local page = panel(rack, 0, 64, W, 334, steel)
	local refresh: () -> ()
	local redraw: { ({ [string]: number }) -> () } = {}
	local function selectPage(index: number)
		tab = index
		turn(0)
		page:ClearAllChildren()
		table.clear(redraw)
		for i, b in nav do
			Cartoon.setButton(b, if i == tab then lime else recess, false)
		end
		local field = fields[tab]
		if tab == 5 then
			local note = label(page, "", 18)
			note.TextWrapped = true
			note.Size = offset(W - 36, 68)
			note.Position = offset(18, 245)
			for i, item in specialties do
				local b = key(page, item.name, 12, 2 + (i - 1) * 60, W - 24, 50, function()
					Remotes.get("LobbyAction"):FireServer("specialty", item.key)
				end)
				table.insert(redraw, function()
					local on = me:GetAttribute(field) == item.key
					Cartoon.setButton(b, if on then lime else recess, false)
					if on then
						note.Text = item.note
					elseif me:GetAttribute(field) == nil then
						note.Text = "기후 운동가"
					end
				end)
			end
		else
			local names: { string } = {}
			if tab == 1 then
				names = Look.faces
			else
				local options = if tab == 2 then Look.hairs elseif tab == 3 then Look.tops else Look.bottoms
				for _, item in options do
					table.insert(names, item.name)
				end
			end
			local cols = if tab == 3 then 2 else 3
			local gap = 8
			local w = (W - 24 - gap * (cols - 1)) / cols
			local h = if tab == 4 then 240 else 116
			for i, name in names do
				local b = key(
					page,
					"",
					12 + (i - 1) % cols * (w + gap),
					2 + ((i - 1) // cols) * (h + gap),
					w,
					h,
					function()
						Remotes.get("LobbyAction"):FireServer("look", { field = field, index = i })
					end
				)
				b.Name = name
				local tile =
					Fitting.view(b, sections[tab], if tab == 1 then 0 elseif tab == 2 and i == 4 then 1.16 else -0.31)
				tile.viewport.Position = offset(0, if tab == 4 then 31 else 3)
				tile.viewport.Size = UDim2.new(1, 0, 1, if tab == 4 then -88 else -32)
				local tag = panel(b, 0, h - 28, w, 28, recess)
				local text = label(tag, name, 18)
				local stroke = b.UIStroke
				table.insert(redraw, function(v)
					local selected = v[field] == i
					local sample = table.clone(v)
					sample[field] = i
					if tab == 1 then
						sample.LookHair = 1
					end
					tile.show(sample)
					Cartoon.setButton(b, if selected then hex("73888D") else hex("53646C"), false)
					tag.BackgroundColor3 = if selected then lime else recess
					text.TextColor3 = if selected then ink else white
					stroke.Thickness = if selected then 3 else 1
					stroke.Color = if selected then lime else ink
				end)
			end
			local dye = dyes[tab]
			local row = colors[tab]
			local pitch = (W - 16) / #row
			for i, c in row do
				local b = key(page, "", 8 + (i - 0.5) * pitch - 21, 270, 42, 42, function()
					Remotes.get("LobbyAction"):FireServer("look", { field = dye, index = i })
				end)
				b.Name = dye .. i
				b.UICorner.CornerRadius = UDim.new(0.5, 0)
				local dot = Cartoon.box(b, offset(14, 14), UDim2.new(0.5, -7, 0.5, -7), Cartoon.contrastText(c), 7, 0)
				table.insert(redraw, function(v)
					local active = tab ~= 2 or v.LookHair ~= 1
					local on = active and v[dye] == i
					b.Visible = active
					Cartoon.setButton(b, c, false)
					b.UIStroke.Color = if on then lime else ink
					b.UIStroke.Thickness = if on then 3 else 1
					dot.Visible = on
				end)
			end
		end
		refresh()
	end
	for i, name in tabs do
		nav[i] = key(rack, name, 12 + (i - 1) * 80, 10, 72, 44, function()
			selectPage(i)
		end)
	end
	refresh = function()
		if not shell.Visible then
			return
		end
		local v = Look.read(me)
		local ready = stage.show(v)
		for _, f in redraw do
			f(v)
		end
		stage.viewport.Visible = ready
	end
	for field in Look.fields do
		track(me:GetAttributeChangedSignal(field):Connect(refresh))
	end
	track(me:GetAttributeChangedSignal("Specialty"):Connect(refresh))
	track(ReplicatedStorage.ChildAdded:Connect(function(child)
		if child.Name == "Wear07" then
			refresh()
		end
	end))
	track(ReplicatedStorage.DescendantAdded:Connect(function(child)
		if
			shell.Visible
			and not stage.viewport.Visible
			and child:IsA("MeshPart")
			and child.Parent
			and child.Parent.Name == "Wear07"
			and Wear.ready()
		then
			refresh()
		end
	end))
	shell:GetPropertyChangedSignal("Visible"):Connect(function()
		drag = nil
		if shell.Visible then
			yaw = -0.23
			zoom = false
			focus.Text = "확대"
			selectPage(tab)
		else
			page:ClearAllChildren()
			table.clear(redraw)
		end
	end)
	shell.Destroying:Connect(function()
		for _, c in connections do
			c:Disconnect()
		end
	end)
	Zones.onResize(function(vp)
		local inset = Zones.topInset()
		local height = math.max(1, vp.Y - inset - 16)
		local portrait = vp.X < height * 0.98
		local width = if portrait then W else 738
		local h = if portrait then 706 else 460
		shell.Position = UDim2.new(0.5, 0, 0.5, inset / 2)
		shell.Size = offset(width, h)
		scale.Scale = math.min(1, (vp.X - 16) / width, height / h)
		rack.Position = if portrait then offset(0, 298) else offset(309, 52)
		mirror.Size = if portrait then offset(W - 24, 234) else offset(288, 384)
	end)
	return shell
end
return Wardrobe
