--!strict
-- 첫 화면: 솔로 플레이 / 멀티 플레이 선택. 파티에 들어가기 전까지 보인다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Cartoon = require(script.Parent.Parent.Cartoon)
local SettingsPanel = require(script.Parent.Parent.SettingsPanel)
local Root = require(script.Parent.Parent.Root)
local Zones = require(script.Parent.Parent.Zones)
local C = Cartoon.color

local Title = {}

function Title.build(parent: Instance): Frame
	local screen = Instance.new("Frame")
	screen.Name = "Title"
	screen.Size = UDim2.fromScale(1, 1)
	screen.BackgroundColor3 = C.night
	screen.BorderSizePixel = 0
	screen.Visible = false
	screen.Parent = parent

	local content = Instance.new("Frame")
	content.BackgroundTransparency = 1
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.5)
	content.Size = UDim2.fromOffset(640, 324)
	content.Parent = screen
	Zones.fitBox(content, 640, 324, 32, 32, false)

	local badge = Cartoon.pill(content, "기후 재난 생존 프로젝트", C.header, 14, 14)
	badge.AnchorPoint = Vector2.new(0.5, 0)
	badge.Position = UDim2.new(0.5, 0, 0, 0)

	local name = Cartoon.text(content, "SHELTER 07", 86, C.sun)
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.new(0.5, 0, 0, 38)
	name.Size = UDim2.fromOffset(600, 104)
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.ink
	stroke.Thickness = 6
	stroke.Parent = name

	local sub = Cartoon.text(content, "탄소를 줄이고 해치를 열어라", 22, C.paper)
	sub.FontFace = Type.body
	sub.AnchorPoint = Vector2.new(0.5, 0)
	sub.Position = UDim2.new(0.5, 0, 0, 152)
	sub.Size = UDim2.fromOffset(560, 30)

	local note = Cartoon.text(content, "", 16, C.sun)
	note.FontFace = Type.body
	note.AnchorPoint = Vector2.new(0.5, 0)
	note.Position = UDim2.new(0.5, 0, 0, 292)
	note.Size = UDim2.fromOffset(580, 26)

	local function join(mode: string)
		note.Text = ""
		Remotes.get("LobbyAction"):FireServer("join", mode)
	end

	local single = Cartoon.button(
		content,
		"싱글 플레이",
		C.green,
		UDim2.fromOffset(268, 60),
		UDim2.new(0.5, -278, 0, 218),
		function()
			join("Single")
		end
	)
	single.TextSize = 24

	local multi = Cartoon.button(
		content,
		"멀티 플레이  2~4인",
		C.water,
		UDim2.fromOffset(268, 60),
		UDim2.new(0.5, 10, 0, 218),
		function()
			join("Multi")
		end
	)
	multi.TextSize = 24

	local setup = Cartoon.button(
		screen,
		"설정",
		C.header,
		UDim2.fromOffset(84, 44),
		UDim2.new(1, -16, 1, -16),
		SettingsPanel.toggle
	)
	setup.AnchorPoint = Vector2.new(1, 1)
	setup.TextSize = 17

	-- 서버가 거절 사유를 LobbyNote 속성으로 알려 준다("문장|시각").
	Root.me():GetAttributeChangedSignal("LobbyNote"):Connect(function()
		local raw = Root.me():GetAttribute("LobbyNote")
		if typeof(raw) == "string" then
			note.Text = raw:match("^(.-)|") or raw
		end
	end)
	return screen
end

return Title
