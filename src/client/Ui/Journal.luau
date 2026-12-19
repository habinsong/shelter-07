--!strict
-- 식탁 공책과 날짜 배지가 같은 일지를 연다. 읽는 쪽은 플레이어마다 다르다.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Story = require(ReplicatedStorage.Shared.Config.Story)
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Actions = require(script.Parent.Parent.Input.Actions)
local Audio = require(script.Parent.Parent.Senses.Audio)
local Cartoon = require(script.Parent.Cartoon)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)

local Journal = {}
local C = Cartoon.color
local px = UDim2.fromOffset
local WIDTH, HEIGHT = 536, 370
local PAPER = Color3.fromHex("FFF8E7")
local BINDING = Color3.fromHex("77452F")

local function build(parent: Instance, close: () -> (), turn: (number) -> ())
	local gui = Instance.new("ScreenGui")
	gui.Name = "DoyunJournal"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 6
	gui.Enabled = false
	gui.Parent = parent

	local cover = Cartoon.box(gui, px(WIDTH, HEIGHT), UDim2.fromScale(0.5, 0.5), BINDING, 14)
	cover.AnchorPoint = Vector2.new(0.5, 0.5)
	cover.Active = true
	Zones.fitBox(cover, WIDTH, HEIGHT, 32, 42, true)
	local paper = Cartoon.box(cover, px(WIDTH - 30, HEIGHT - 22), px(19, 10), PAPER, 8, 1.5)
	local bar = Cartoon.headerBar(paper, 62, 8)
	local portrait = Cartoon.face(bar, "doyun", 44)
	portrait.Position = px(29, 9)
	local heading = Cartoon.text(bar, "도윤이의 일지", 22, C.paper)
	heading.Size = px(220, 62)
	heading.Position = px(87, 0)
	heading.TextXAlignment = Enum.TextXAlignment.Left
	local dismiss = Cartoon.button(bar, "닫기", C.paperDim, px(74, 40), px(418, 11), close)
	dismiss.Name = "Close"
	dismiss.TextSize = 17
	dismiss.Modal = true

	for y = 37, 337, 60 do
		Cartoon.box(cover, px(29, 8), px(3, y), C.paperDim, 4, 1.5)
	end
	local day = Cartoon.text(paper, "", 18, BINDING)
	day.Size = px(80, 43)
	day.Position = px(26, 78)
	local title = Cartoon.text(paper, "", 26, C.ink)
	title.Position = px(114, 78)
	title.Size = px(362, 43)
	title.TextXAlignment = Enum.TextXAlignment.Left
	Cartoon.box(paper, px(439, 2), px(37, 129), Color3.fromHex("D9C7A7"), 0, 0)
	local body = Cartoon.text(paper, "", 22, C.ink)
	body.Name = "Entry"
	body.FontFace = Type.body
	body.Position = px(37, 146)
	body.Size = px(440, 132)
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top

	local prev = Cartoon.button(paper, "이전", C.paperDim, px(109, 46), px(35, 286), function()
		turn(-1)
	end)
	local nextPage = Cartoon.button(paper, "다음", C.sun, px(109, 46), px(369, 286), function()
		turn(1)
	end)
	prev.Name, nextPage.Name = "Previous", "Next"
	local function keyLabels()
		local device = Actions.device()
		if device == "Keyboard" then
			prev.Text, nextPage.Text = "Z  이전", "다음  X"
		elseif device == "Gamepad" then
			prev.Text, nextPage.Text = "LB  이전", "다음  RB"
		else
			prev.Text, nextPage.Text = "이전", "다음"
		end
	end
	Actions.onDevice(keyLabels)
	keyLabels()
	local count = Cartoon.text(paper, "", 17, C.muted)
	count.Size = px(193, 46)
	count.Position = px(159, 286)
	local function show(index: number, latest: number, total: number)
		local entry = Story.chapter(index, total)
		day.Text = ("%d일차"):format(index)
		title.Text = entry.title
		body.Text = Cartoon.lines(entry.diary)
		count.Text = ("%d / %d"):format(index, latest)
		Cartoon.setButton(prev, nil, index <= 1)
		Cartoon.setButton(nextPage, nil, index >= latest)
	end
	return gui, show
end

function Journal.start(): () -> ()
	local state = ReplicatedStorage:WaitForChild("ShelterState")
	local me, root = Root.me(), Root.gui()
	local choice, tuner = root:WaitForChild("Choice"), root:WaitForChild("Tuner")
	local settings = root:WaitForChild("SettingsPanel"):FindFirstChildOfClass("Frame")
	local input = Actions.context("JournalPages", true)
	input.Enabled = false
	local index = 0
	local latest, total = 0, 0
	local gui: ScreenGui
	local show: (number, number, number) -> ()

	local function close()
		gui.Enabled = false
		input.Enabled = false
		me:SetAttribute("ReadingJournal", nil)
	end

	local function turn(delta: number)
		if latest < 1 then
			return
		end
		local page = math.clamp(index + delta, 1, latest)
		if page ~= index then
			index = page
			show(index, latest, total)
			Audio.play2D("PageTurn", 0.5)
		end
	end
	gui, show = build(root, close, turn)

	local function ready(): boolean
		return state:GetAttribute("RunActive") == true
			and latest > 0
			and me:GetAttribute("InRun") == true
			and not me:GetAttribute("InVr")
			and not me:GetAttribute("Downed")
			and not (settings and settings.Visible)
			and not choice:FindFirstChildOfClass("Frame")
			and not tuner:FindFirstChildOfClass("Frame")
	end

	local function toggle()
		if gui.Enabled then
			close()
		elseif ready() then
			me:SetAttribute("ReadingJournal", true)
			index = 0
			turn(latest)
			gui.Enabled = true
			input.Enabled = true
		end
	end
	local function sync()
		total = state:GetAttribute("TotalDays") or 0
		latest = math.min(total, state:GetAttribute("Day") or 0)
		if gui.Enabled then
			if not ready() then
				close()
			else
				index = math.min(index, latest)
				show(index, latest, total)
			end
		end
	end

	Actions.bind(Actions.context("JournalShortcut"), "Journal", { Enum.KeyCode.J, Enum.KeyCode.DPadDown }, toggle)
	Actions.bind(input, "Previous", { Enum.KeyCode.Z, Enum.KeyCode.ButtonL1 }, function()
		turn(-1)
	end)
	Actions.bind(input, "Next", { Enum.KeyCode.X, Enum.KeyCode.ButtonR1 }, function()
		turn(1)
	end)
	Actions.bind(input, "Close", { Enum.KeyCode.Q, Enum.KeyCode.ButtonB }, close)
	for _, key in { "RunActive", "Day", "TotalDays" } do
		state:GetAttributeChangedSignal(key):Connect(sync)
	end
	for _, key in { "InRun", "InVr", "Downed" } do
		me:GetAttributeChangedSignal(key):Connect(sync)
	end
	choice.ChildAdded:Connect(sync)
	tuner.ChildAdded:Connect(sync)
	if settings then
		settings:GetPropertyChangedSignal("Visible"):Connect(sync)
	end
	sync()

	-- 식사(E/X)와 다른 키를 써서 밤에도 두 동작을 구분한다.
	local function attach(page: Instance)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ReadJournal"
		prompt.ActionText = "도윤이의 일지"
		prompt.KeyboardKeyCode = Enum.KeyCode.F
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		prompt.MaxActivationDistance = 6
		prompt.RequiresLineOfSight = false
		prompt.UIOffset = Vector2.new(0, -90)
		local function update()
			prompt.Enabled = state:GetAttribute("RunActive") == true
		end
		local active = state:GetAttributeChangedSignal("RunActive"):Connect(update)
		prompt.Destroying:Once(function()
			active:Disconnect()
		end)
		prompt.Triggered:Connect(toggle)
		update()
		prompt.Parent = page
	end
	CollectionService:GetInstanceAddedSignal("DoyunJournal"):Connect(attach)
	for _, page in CollectionService:GetTagged("DoyunJournal") do
		attach(page)
	end
	return toggle
end

return Journal
