--!strict
-- 이야기 전달: 로비의 도입 브리핑 4컷(서아 무전), 새벽 도윤이의 일지, 예보 서아 방송.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Story = require(ReplicatedStorage.Shared.Config.Story)
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Audio = require(script.Parent.Parent.Senses.Audio)
local Actions = require(script.Parent.Parent.Input.Actions)
local Cartoon = require(script.Parent.Cartoon)
local Speech = require(script.Parent.Speech)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local StoryCard = {}

local BUBBLE_SECONDS = 14
-- 쓰는 장치에 맞춘 조작 안내와 쪽 넘김 안내
local GUIDE: { [string]: string } = {
	Keyboard = "E 길게 누르기: 작동   /   V: 시점 전환   /   M: 설정",
	Gamepad = "X 길게 누르기: 작동   /   R3: 시점 전환   /   ↑: 설정",
	Touch = "버튼 길게 누르기: 작동   /   우측 버튼: 시점 전환",
}
local NEXT: { [string]: string } = { Keyboard = "클릭 또는 Space", Gamepad = "A", Touch = "화면 터치" }
local gui: ScreenGui
local day, total = 0, 0

local function intro()
	local screen = Instance.new("Frame")
	screen.Size = UDim2.fromScale(1, 1)
	screen.BackgroundColor3 = C.night
	screen.BorderSizePixel = 0
	screen.ZIndex = 10
	screen.Parent = gui

	local pages: { string } = {}
	for _, t in Story.intro do
		table.insert(pages, (t:gsub("{N}일", "7일 또는 15일")))
	end

	local W, H = 600, 236
	local card = Cartoon.box(screen, UDim2.fromOffset(W, H), UDim2.fromScale(0.5, 0.5), C.paper, 16, 2.5)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.ClipsDescendants = true
	card.ZIndex = 11
	Zones.fitBox(card, W, H, 28, 32, true)

	local bar = Cartoon.headerBar(card, 42, 16, C.header, 12)

	local speaker = Cartoon.text(bar, "서아 (관측소 07)", 17, Color3.new(1, 1, 1))
	speaker.Position = UDim2.fromOffset(20, 0)
	speaker.Size = UDim2.fromOffset(260, 42)
	speaker.TextXAlignment = Enum.TextXAlignment.Left
	speaker.ZIndex = 13

	local faceHolder = Instance.new("Frame")
	faceHolder.BackgroundTransparency = 1
	faceHolder.Position = UDim2.fromOffset(22, 62)
	faceHolder.Size = UDim2.fromOffset(92, 92)
	faceHolder.ZIndex = 12
	faceHolder.Parent = card
	local face = Cartoon.face(faceHolder, "seoa", 92)
	face.ZIndex = 12

	local body = Instance.new("TextLabel")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(134, 58)
	body.Size = UDim2.new(1, -156, 0, 118)
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Center
	body.FontFace = Type.body
	body.TextSize = 21
	body.LineHeight = 1.35
	body.TextColor3 = C.ink
	body.ZIndex = 12
	body.Parent = card

	local footer = Instance.new("Frame")
	footer.Size = UDim2.new(1, 0, 0, 42)
	footer.Position = UDim2.new(0, 0, 1, -42)
	footer.BackgroundColor3 = C.paperDim
	footer.BorderSizePixel = 0
	footer.ZIndex = 12
	footer.Parent = card
	Cartoon.round(footer, 16)
	local footerTop = Instance.new("Frame")
	footerTop.Size = UDim2.new(1, 0, 0, 16)
	footerTop.BackgroundColor3 = C.paperDim
	footerTop.BorderSizePixel = 0
	footerTop.ZIndex = 12
	footerTop.Parent = footer

	local device = Actions.device()
	local keys = Cartoon.text(footer, GUIDE[device], 14, C.muted)
	keys.FontFace = Type.body
	keys.Position = UDim2.fromOffset(20, 0)
	keys.Size = UDim2.fromOffset(350, 42)
	keys.TextXAlignment = Enum.TextXAlignment.Left
	keys.ZIndex = 13

	local hint = Cartoon.text(footer, "", 15, C.ink)
	hint.AnchorPoint = Vector2.new(1, 0)
	hint.Position = UDim2.new(1, -20, 0, 0)
	hint.Size = UDim2.fromOffset(190, 42)
	hint.TextXAlignment = Enum.TextXAlignment.Right
	hint.ZIndex = 13

	local page = 0
	local conn: RBXScriptConnection? = nil
	local phaseConn: RBXScriptConnection? = nil
	local input = Actions.context("StoryInput", true)
	local function close()
		input:Destroy()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		if phaseConn then
			phaseConn:Disconnect()
			phaseConn = nil
		end
		if screen.Parent then
			screen:Destroy()
		end
	end

	local skip = Cartoon.button(bar, "건너뛰기", C.off, UDim2.fromOffset(82, 28), UDim2.new(1, -94, 0, 7), close)
	skip.TextSize = 13
	skip.ZIndex = 13

	local function show()
		page += 1
		if page > #pages then
			close()
			return
		end
		body.Text = Cartoon.lines(pages[page])
		hint.Text = ("%d / %d   %s"):format(page, #pages, NEXT[device])
	end

	local function turn()
		Audio.play2D("PageTurn", 0.55)
		show()
	end
	conn = UserInputService.InputBegan:Connect(function(press, processed)
		if processed then
			return
		end
		local t = press.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			turn()
		end
	end)
	Actions.bind(input, "NextPage", { Enum.KeyCode.Space, Enum.KeyCode.ButtonA }, turn)
	show()
	phaseConn = Remotes.get("Phase").OnClientEvent:Connect(function(phase: string)
		if phase ~= "Lobby" and screen.Parent then
			close()
		end
	end)
end

function StoryCard.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "StoryCard"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 8
	gui.Parent = Root.gui()

	local state = ReplicatedStorage:WaitForChild("ShelterState")
	day = state:GetAttribute("Day") or 0
	total = state:GetAttribute("TotalDays") or 0

	Remotes.get("Phase").OnClientEvent:Connect(function(phase: string, d: number, _, t: number)
		day, total = d, t
		if phase == "Dawn" then
			local c = Story.chapter(d, t)
			Speech.say("doyun", ("%d일차 %s"):format(d, c.title), c.diary, BUBBLE_SECONDS)
		end
	end)

	state:GetAttributeChangedSignal("ForecastOpen"):Connect(function()
		if state:GetAttribute("ForecastOpen") == true and day > 0 then
			Speech.say("seoa", "관측소 07", Story.chapter(day, total).radio, BUBBLE_SECONDS)
		end
	end)
end

StoryCard.intro = intro

return StoryCard
