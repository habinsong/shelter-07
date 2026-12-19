--!strict
-- 화면 위 가운데: 일차 배지, 하루 진행 막대(새벽/낮/해질녘/밤), 남은 시간.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Balance = require(ReplicatedStorage.Shared.Config.Balance)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Cartoon = require(script.Parent.Cartoon)
local Zones = require(script.Parent.Zones)
local Root = require(script.Parent.Root)
local C = Cartoon.color

local TimeHud = {}

local PHASE_NAME = { Dawn = "새벽", Day = "낮", Dusk = "해질녘", Night = "밤" }
local PANEL_W, PANEL_H = Zones.CENTER_W, 58
local BAR_X, BAR_W = 108, 214

function TimeHud.start(toggleJournal: (() -> ())?)
	local gui = Instance.new("ScreenGui")
	gui.Name = "TimeHud"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 3
	gui.Parent = Root.gui()
	Zones.fitTop(gui, "center")
	local state = ReplicatedStorage:WaitForChild("ShelterState")

	local panel = Cartoon.box(gui, UDim2.fromOffset(PANEL_W, PANEL_H), Zones.center(PANEL_W, 10), C.paper, 14, 2.5)
	panel.Visible = false

	local badge = Cartoon.box(panel, UDim2.fromOffset(88, 40), UDim2.fromOffset(9, 9), C.header, 10, 0)
	local dayText = Cartoon.text(badge, "", 18, Color3.new(1, 1, 1))
	dayText.Size = UDim2.fromScale(1, 1)
	if toggleJournal then
		local open = Instance.new("TextButton")
		open.Name = "OpenJournal"
		open.Size = UDim2.fromScale(1, 1)
		open.BackgroundTransparency = 1
		open.Text = ""
		open.Parent = badge
		open.Activated:Connect(toggleJournal)
		local tag = Cartoon.text(open, "도윤이의 일지", 13, C.sun)
		tag.Size = UDim2.fromOffset(88, 18)
		tag.Position = UDim2.fromOffset(0, 20)
		local function sync()
			local me = Root.me()
			open.Visible = me:GetAttribute("InRun") == true
				and not me:GetAttribute("InVr")
				and not me:GetAttribute("Downed")
			dayText.Size = UDim2.fromOffset(88, if open.Visible then 22 else 40)
			dayText.TextSize = if open.Visible then 15 else 18
		end
		for _, key in { "InRun", "Downed", "InVr" } do
			Root.me():GetAttributeChangedSignal(key):Connect(sync)
		end
		sync()
	end

	local phaseText = Cartoon.text(panel, "", 14, C.muted)
	phaseText.Position = UDim2.fromOffset(BAR_X, 6)
	phaseText.Size = UDim2.fromOffset(100, 18)
	phaseText.TextXAlignment = Enum.TextXAlignment.Left

	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(BAR_X, 29)
	track.Size = UDim2.fromOffset(BAR_W, 16)
	track.BackgroundColor3 = C.ink
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.Parent = panel
	Cartoon.round(track, 8)
	Cartoon.outline(track, 2)

	local len = Balance.DayLength
	local cuts = {
		{ 0, Balance.DawnEnd, C.dawn },
		{ Balance.DawnEnd, Balance.DuskStart, C.sky },
		{ Balance.DuskStart, Balance.NightStart, C.dusk },
		{ Balance.NightStart, len, C.night },
	}
	local R = 8
	local order = { #cuts, 1 }
	for i = 2, #cuts - 1 do
		table.insert(order, i)
	end
	for _, i in order do
		local c = cuts[i]
		local seg = Instance.new("Frame")
		local x, w = c[1] / len, (c[2] - c[1]) / len
		if i == 1 then
			seg.Position = UDim2.fromScale(x, 0)
			seg.Size = UDim2.new(w, R, 1, 0)
			Cartoon.round(seg, R)
		elseif i == #cuts then
			seg.Position = UDim2.new(x, -R, 0, 0)
			seg.Size = UDim2.new(w, R, 1, 0)
			Cartoon.round(seg, R)
		else
			seg.Position = UDim2.fromScale(x, 0)
			seg.Size = UDim2.fromScale(w, 1)
		end
		seg.BackgroundColor3 = c[3]
		seg.BorderSizePixel = 0
		seg.Parent = track
	end

	local marker = Instance.new("Frame")
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Position = UDim2.fromOffset(BAR_X, 37)
	marker.Size = UDim2.fromOffset(22, 22)
	marker.BackgroundColor3 = C.sun
	marker.BorderSizePixel = 0
	marker.ZIndex = 3
	marker.Parent = panel
	Cartoon.round(marker, 22)
	Cartoon.outline(marker, 2)

	local bite = Instance.new("Frame")
	bite.AnchorPoint = Vector2.new(0.5, 0.5)
	bite.Position = UDim2.fromScale(0.72, 0.4)
	bite.Size = UDim2.fromOffset(14, 14)
	bite.BackgroundColor3 = C.night
	bite.BorderSizePixel = 0
	bite.Visible = false
	bite.ZIndex = 4
	bite.Parent = marker
	Cartoon.round(bite, 14)

	local clock = Cartoon.text(panel, "", 22, C.ink)
	clock.Position = UDim2.fromOffset(BAR_X + BAR_W + 8, 9)
	clock.Size = UDim2.fromOffset(56, 40)
	clock.TextXAlignment = Enum.TextXAlignment.Right

	local total = state:GetAttribute("TotalDays") or 0
	local function refreshDay()
		local d = state:GetAttribute("Day") or 0
		local td = state:GetAttribute("TotalDays")
		if typeof(td) == "number" and td > 0 then
			total = td
		end
		dayText.Text = if total > 0 then ("%d/%d일"):format(d, total) else ("%d일차"):format(d)
	end

	Remotes.get("Phase").OnClientEvent:Connect(function(phase: string, _, _, t: number)
		panel.Visible = phase ~= "Lobby" and phase ~= "Ended"
		total = t
		refreshDay()
	end)
	state:GetAttributeChangedSignal("Day"):Connect(refreshDay)
	local initPhase = state:GetAttribute("Phase") or "Lobby"
	panel.Visible = initPhase ~= "Lobby" and initPhase ~= "Ended"

	RunService.Heartbeat:Connect(function()
		if not panel.Visible then
			return
		end
		local startAt = state:GetAttribute("DayStartAt")
		local dayLen = state:GetAttribute("DayLen")
		if typeof(startAt) ~= "number" or typeof(dayLen) ~= "number" then
			return
		end
		local f = math.clamp((workspace:GetServerTimeNow() - startAt) / dayLen, 0, 1)
		marker.Position = UDim2.fromOffset(BAR_X + f * BAR_W, 37)
		local left = math.max(0, math.ceil(dayLen * (1 - f)))
		clock.Text = ("%d:%02d"):format(left // 60, left % 60)
		local sec = f * len
		local ph = "Night"
		if sec < Balance.DawnEnd then
			ph = "Dawn"
		elseif sec < Balance.DuskStart then
			ph = "Day"
		elseif sec < Balance.NightStart then
			ph = "Dusk"
		end
		phaseText.Text = PHASE_NAME[ph]
		local night = ph == "Night"
		marker.BackgroundColor3 = if night then C.moon else C.sun
		bite.Visible = night
	end)
end

return TimeHud
