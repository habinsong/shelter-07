--!strict
-- 선택 카드: 화면 하단 중앙에 두 갈래 선택지가 뜬다. 키캡(1·2)으로 단축키를 바로 보여 준다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Audio = require(script.Parent.Parent.Senses.Audio)
local Actions = require(script.Parent.Parent.Input.Actions)
local Cartoon = require(script.Parent.Cartoon)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local Choice = {}

type Offer = { title: string, body: string, a: string, b: string, seconds: number }

local W, H = 500, 212
local RESULT_SECONDS = 4
local RESULT_H = 112
local KEYCAPS = { Keyboard = { "1", "2" }, Gamepad = { "←", "→" } }

function Choice.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Choice"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 7
	gui.Parent = Root.gui()

	local card: Frame? = nil
	local buttons: { TextButton } = {}
	local vote: (number) -> () = function() end
	local input = Actions.context("ChoiceInput", true)
	input.Enabled = false

	local function close(silent: boolean?)
		local hadCard = card ~= nil
		if card then
			card:Destroy()
			card = nil
		end
		buttons = {}
		vote = function() end
		input.Enabled = false
		if hadCard and not silent then
			Audio.play2D("Ready", 0.5)
		end
	end

	Remotes.get("ChoiceOpen").OnClientEvent:Connect(function(offer: Offer)
		close(true)
		Audio.play2D("PageTurn", 0.55)
		local f = Cartoon.box(gui, UDim2.fromOffset(W, H), UDim2.new(0.5, 0, 1, H + 20), C.paper, 14, 2.5)
		f.AnchorPoint = Vector2.new(0.5, 1)
		f.ClipsDescendants = true
		Zones.fitBox(f, W, H, 24, 24, false, 0.56)
		card = f

		local bar = Cartoon.headerBar(f, 44, 14)

		local head = Cartoon.text(bar, offer.title, 20, Color3.new(1, 1, 1))
		head.Position = UDim2.fromOffset(20, 0)
		head.Size = UDim2.new(1, -120, 1, 0)
		head.TextXAlignment = Enum.TextXAlignment.Left
		head.ZIndex = 2

		local pill = Cartoon.pill(bar, "긴급 결정", C.sun, 13, 9)
		pill.AnchorPoint = Vector2.new(1, 0.5)
		pill.Position = UDim2.new(1, -16, 0.5, 0)
		pill.ZIndex = 2

		local body = Cartoon.text(f, Cartoon.lines(offer.body), 17, C.ink)
		body.FontFace = Type.body
		body.LineHeight = 1.3
		body.TextWrapped = true
		body.TextXAlignment = Enum.TextXAlignment.Left
		body.TextYAlignment = Enum.TextYAlignment.Center
		body.Position = UDim2.fromOffset(20, 52)
		body.Size = UDim2.new(1, -40, 0, 58)

		local function pick(i: number)
			for n, b in buttons do
				b:SetAttribute("Locked", true)
				Cartoon.setButton(b, if n == i then C.green else C.off, n ~= i)
			end
			Remotes.get("ChoiceVote"):FireServer(i)
			vote = function() end
			input.Enabled = false
		end
		vote = pick
		input.Enabled = true
		local caps = (KEYCAPS :: any)[Actions.device()]

		local labels = { offer.a, offer.b }
		local btnW = (W - 40 - 12) // 2
		for i = 1, 2 do
			local x = 20 + (i - 1) * (btnW + 12)
			local btn = Cartoon.button(
				f,
				"",
				if i == 1 then C.water else C.header,
				UDim2.fromOffset(btnW, 48),
				UDim2.fromOffset(x, 122),
				function()
					vote(i)
				end
			)
			local lbl = Cartoon.text(btn, labels[i], 16, Color3.new(1, 1, 1))
			lbl.TextWrapped = true
			if not caps then
				lbl.Position = UDim2.fromOffset(10, 0)
				lbl.Size = UDim2.new(1, -20, 1, 0)
				lbl.TextXAlignment = Enum.TextXAlignment.Center
			else
				local key = Cartoon.box(btn, UDim2.fromOffset(26, 26), UDim2.fromOffset(10, 11), C.paper, 6, 0)
				local kt = Cartoon.text(key, caps[i], 15, C.ink)
				kt.Size = UDim2.fromScale(1, 1)
				lbl.Position = UDim2.fromOffset(44, 0)
				lbl.Size = UDim2.new(1, -52, 1, 0)
				lbl.TextXAlignment = Enum.TextXAlignment.Left
			end
			buttons[i] = btn
		end

		local track = Instance.new("Frame")
		track.BackgroundColor3 = C.paperDim
		track.BorderSizePixel = 0
		track.ClipsDescendants = true
		track.Position = UDim2.new(0, 20, 1, -24)
		track.Size = UDim2.new(1, -40, 0, 10)
		track.Parent = f
		Cartoon.round(track, 5)
		Cartoon.outline(track, 1.5)

		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = C.sun
		fill.BorderSizePixel = 0
		fill.Size = UDim2.fromScale(1, 1)
		fill.Parent = track
		Cartoon.round(fill, 5)
		TweenService
			:Create(fill, TweenInfo.new(offer.seconds, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) })
			:Play()
		TweenService:Create(f, TweenInfo.new(0.32, Enum.EasingStyle.Back), {
			Position = UDim2.new(0.5, 0, 1, -18),
		}):Play()
	end)

	Remotes.get("ChoiceClose").OnClientEvent:Connect(function(result: string)
		local f = card
		if not f then
			return
		end
		for _, ch in f:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		buttons = {}
		vote = function() end
		input.Enabled = false
		Audio.play2D("Ready", 0.5)

		TweenService:Create(f, TweenInfo.new(0.22), {
			Size = UDim2.fromOffset(W, RESULT_H),
			Position = UDim2.new(0.5, 0, 1, -18),
		}):Play()

		local pill = Cartoon.pill(f, "결정 결과", C.header, 13, 9)
		pill.Position = UDim2.fromOffset(20, 14)

		local t = Cartoon.text(f, Cartoon.lines(result), 18, C.ink)
		t.FontFace = Type.body
		t.LineHeight = 1.25
		t.TextWrapped = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.Position = UDim2.fromOffset(20, 44)
		t.Size = UDim2.new(1, -40, 1, -54)

		task.delay(RESULT_SECONDS, function()
			if card == f then
				local out =
					TweenService:Create(f, TweenInfo.new(0.24), { Position = UDim2.new(0.5, 0, 1, RESULT_H + 20) })
				out:Play()
				out.Completed:Wait()
				if card == f then
					close(true)
				end
			end
		end)
	end)

	Actions.bind(input, "VoteA", { Enum.KeyCode.One, Enum.KeyCode.DPadLeft }, function()
		vote(1)
	end)
	Actions.bind(input, "VoteB", { Enum.KeyCode.Two, Enum.KeyCode.DPadRight }, function()
		vote(2)
	end)

	local state = ReplicatedStorage:WaitForChild("ShelterState")
	state:GetAttributeChangedSignal("Phase"):Connect(function()
		local ph = state:GetAttribute("Phase")
		if ph == "Lobby" or ph == "Ended" then
			close(true)
		end
	end)
end

return Choice
