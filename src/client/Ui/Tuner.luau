--!strict
-- 라디오 주파수 맞추기 미니게임: 바늘이 초록 구간을 지날 때 정지한다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local Audio = require(script.Parent.Parent.Senses.Audio)
local Actions = require(script.Parent.Parent.Input.Actions)
local Cartoon = require(script.Parent.Cartoon)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local Tuner = {}

local W, H = 480, 206
local TRACK_W = 432
local ZONE = 0.16
local SPEED = 0.9
local LIMIT = 8
local RESULT_TEXT = {
	[0] = "신호 놓침, 잡음만 들려",
	[1] = "신호 포착, 예보 수신",
	[2] = "완벽 수신, 또렷한 예보",
}
local RESULT_COLOR = {
	[0] = C.red,
	[1] = C.water,
	[2] = C.green,
}

function Tuner.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Tuner"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 7
	gui.Parent = Root.gui()

	local card: Frame? = nil
	local conn: RBXScriptConnection? = nil
	-- 바늘이 움직이는 동안만 켠다. 스페이스와 A 버튼이 점프로도 눌리지 않게 막는다.
	local input = Actions.context("TuneInput", true)
	input.Enabled = false
	local stop: () -> () = function() end
	Actions.bind(input, "TuneStop", { Enum.KeyCode.Space, Enum.KeyCode.ButtonA }, function()
		stop()
	end)

	local function close()
		input.Enabled = false
		stop = function() end
		if conn then
			conn:Disconnect()
			conn = nil
		end
		if card then
			card:Destroy()
			card = nil
		end
	end

	Remotes.get("TuneOpen").OnClientEvent:Connect(function()
		close()
		local f = Cartoon.box(gui, UDim2.fromOffset(W, H), UDim2.new(0.5, 0, 1, H + 20), C.paper, 14, 2.5)
		f.AnchorPoint = Vector2.new(0.5, 1)
		f.ClipsDescendants = true
		Zones.fitBox(f, W, H, 24, 24, false, 0.56)
		card = f

		local bar = Cartoon.headerBar(f, 42, 14)

		local head = Cartoon.text(bar, "라디오 주파수", 20, Color3.new(1, 1, 1))
		head.Position = UDim2.fromOffset(20, 0)
		head.Size = UDim2.new(1, -120, 1, 0)
		head.TextXAlignment = Enum.TextXAlignment.Left
		head.ZIndex = 2

		local pill = Cartoon.pill(bar, "통신실", C.sky, 13, 9)
		pill.AnchorPoint = Vector2.new(1, 0.5)
		pill.Position = UDim2.new(1, -16, 0.5, 0)
		pill.ZIndex = 2

		local note = Cartoon.text(f, "초록 구간에서 정지", 15, C.muted)
		note.FontFace = Type.body
		note.Position = UDim2.fromOffset(24, 52)
		note.Size = UDim2.new(1, -48, 0, 22)

		local trackWrap = Instance.new("Frame")
		trackWrap.BackgroundTransparency = 1
		trackWrap.Position = UDim2.fromOffset((W - TRACK_W) // 2, 84)
		trackWrap.Size = UDim2.fromOffset(TRACK_W, 30)
		trackWrap.Parent = f

		local isComms = Root.me():GetAttribute("Specialty") == "Comms"
		local zoneW = if isComms then ZONE * 1.5 else ZONE
		local speed = if isComms then SPEED * 0.82 else SPEED
		local track = Cartoon.box(trackWrap, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), C.ink, 8, 2)
		track.ClipsDescendants = true
		local center = 0.2 + math.random() * 0.6

		local zone = Instance.new("Frame")
		zone.BackgroundColor3 = C.green
		zone.BorderSizePixel = 0
		zone.Size = UDim2.new(zoneW, 0, 1, 0)
		zone.Position = UDim2.fromScale(center - zoneW / 2, 0)
		zone.Parent = track

		local core = Instance.new("Frame")
		core.BackgroundColor3 = C.sun
		core.BorderSizePixel = 0
		core.Size = UDim2.new(0.3, 0, 1, 0)
		core.Position = UDim2.fromScale(0.35, 0)
		core.Parent = zone

		local needle = Instance.new("Frame")
		needle.BackgroundColor3 = C.red
		needle.BorderSizePixel = 0
		needle.Size = UDim2.new(0, 6, 1, 10)
		needle.AnchorPoint = Vector2.new(0.5, 0.5)
		needle.Position = UDim2.fromScale(0, 0.5)
		needle.ZIndex = 3
		needle.Parent = trackWrap
		Cartoon.round(needle, 3)
		Cartoon.outline(needle, 1.5)

		local pos = 0
		local done = false
		local t0 = os.clock()
		local function finish()
			if done then
				return
			end
			done = true
			local off = math.abs(pos - center)
			local score = if off <= zoneW * 0.18 then 2 elseif off <= zoneW / 2 then 1 else 0
			Remotes.get("TuneResult"):FireServer(score)
			if score == 0 then
				Audio.play2D("TuneFail", 0.65)
			elseif score == 2 then
				Audio.play2D("Ready", 0.7)
			else
				Audio.play2D("Radio", 0.6)
			end
			for _, b in f:GetChildren() do
				if b:IsA("TextButton") then
					b:Destroy()
				end
			end
			note.FontFace = Type.stencil
			note.TextSize = 18
			note.TextColor3 = RESULT_COLOR[score]
			note.Text = RESULT_TEXT[score]
			task.delay(1.3, function()
				if card == f then
					local out = TweenService:Create(f, TweenInfo.new(0.24), { Position = UDim2.new(0.5, 0, 1, H + 20) })
					out:Play()
					out.Completed:Wait()
					if card == f then
						close()
					end
				end
			end)
			input.Enabled = false
			if conn then
				conn:Disconnect()
				conn = nil
			end
		end

		stop = finish
		input.Enabled = true

		conn = RunService.RenderStepped:Connect(function()
			local t = (os.clock() - t0) * speed
			pos = math.abs((t % 2) - 1)
			needle.Position = UDim2.fromScale(pos, 0.5)
			if os.clock() - t0 > LIMIT then
				finish()
			end
		end)

		local device = Actions.device()
		local isTouch = device == "Touch"
		local stopBtn = Cartoon.button(
			f,
			if isTouch then "정지" else "",
			C.water,
			UDim2.fromOffset(188, 46),
			UDim2.new(0.5, -94, 0, 138),
			finish
		)
		if isTouch then
			stopBtn.TextSize = 20
		else
			local key = Cartoon.box(stopBtn, UDim2.fromOffset(62, 24), UDim2.fromOffset(12, 11), C.paper, 6, 0)
			local kt = Cartoon.text(key, if device == "Gamepad" then "A" else "Space", 13, C.ink)
			kt.Size = UDim2.fromScale(1, 1)
			local bl = Cartoon.text(stopBtn, "정지", 19, Color3.new(1, 1, 1))
			bl.Position = UDim2.fromOffset(82, 0)
			bl.Size = UDim2.new(1, -92, 1, 0)
			bl.TextXAlignment = Enum.TextXAlignment.Left
		end

		TweenService:Create(f, TweenInfo.new(0.32, Enum.EasingStyle.Back), {
			Position = UDim2.new(0.5, 0, 1, -18),
		}):Play()
	end)

	local state = ReplicatedStorage:WaitForChild("ShelterState")
	state:GetAttributeChangedSignal("Phase"):Connect(function()
		local ph = state:GetAttribute("Phase")
		if ph == "Lobby" or ph == "Ended" then
			close()
		end
	end)
	state:GetAttributeChangedSignal("ForecastOpen"):Connect(function()
		if state:GetAttribute("ForecastOpen") ~= true then
			close()
		end
	end)
end

return Tuner
