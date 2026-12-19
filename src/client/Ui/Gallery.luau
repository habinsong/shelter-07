--!strict
-- 편집 모드 UI 미리보기. Studio 명령창에서 실행한다(Play에서는 쓰지 않는다):
--   local c = game.StarterPlayer.StarterPlayerScripts.Client:Clone(); c.Parent = game.StarterPlayer.StarterPlayerScripts
--   print(require(c.Ui.Gallery).run()); c:Destroy()
-- 실제 UI 모듈을 데모 상태로 돌리고, 서버 이벤트는 가짜 리모트로 직접 일으켜서 진짜 팝업 코드를 태운다.
-- 결과 ScreenGui는 StarterGui에 복사해 둔다(Root.PREVIEW_ATTR 표시). Play 때는 Root.clearPreview가 지운다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Lighting = game:GetService("Lighting")
local Root = require(script.Parent.Root)

local Gallery = {}
-- 실행 중 진행 기록. 멈췄을 때 어디까지 갔는지 볼 수 있다.
Gallery.report = {} :: { string }

-- 처음부터 켜 두는 화면(HUD). 나머지는 꺼 두고 Explorer에서 Enabled로 하나씩 켜 본다.
-- 터치 전용 버튼(ViewButton)은 터치 기기에서만 만들어져서 미리보기에 없다.
local ON = { TimeHud = true, NeedsHud = true, Objective = true, Speech = true }

local DEMO_STATE = {
	Phase = "Day",
	RunActive = true,
	Day = 3,
	TotalDays = 7,
	DayLen = 60,
	Air = 68,
	Water = 54,
	Power = 41,
	Warmth = 62,
	Food = 35,
	Carbon = 46,
	CarbonHistory = "0,6,14,14,22,31,46",
	CleanShare = 38,
}
local DEMO_ME = {
	Health = 100,
	Calm = 65,
	InParty = true,
	InRun = true,
	IsHost = true,
	LookFace = 1,
	LookSkin = 1,
	Specialty = "Fix",
}
local DEMO_PARTY = {
	mode = "Multi",
	max = 4,
	difficulty = "Normal",
	days = 15,
	canStart = true,
	members = {
		{ id = 1, name = "하빈", ready = true, host = true, spec = "Fix" },
		{ id = 2, name = "서아", ready = true, host = false, spec = "Cook" },
		{ id = 3, name = "도윤이", ready = false, host = false, spec = "Care" },
	},
}

-- Remotes.get을 가짜로 바꿔서 OnClientEvent 핸들러를 모으고, 필요할 때 직접 부른다.
local function mockRemotes(Remotes: any)
	local handlers: { [string]: { (...any) -> () } } = {}
	local mocks: { [string]: any } = {}
	local function signal(list: { (...any) -> () })
		return {
			Connect = function(_, fn: (...any) -> ())
				table.insert(list, fn)
				return { Disconnect = function() end }
			end,
		}
	end
	Remotes.get = function(name: string)
		local m = mocks[name]
		if not m then
			local list = {}
			handlers[name] = list
			m = { OnClientEvent = signal(list), OnServerEvent = signal(list), FireServer = function() end }
			mocks[name] = m
		end
		return m
	end
	return function(name: string, ...: any)
		for _, fn in handlers[name] or {} do
			task.spawn(fn, ...)
		end
	end
end

local function setAll(inst: Instance, values: { [string]: any })
	for k, v in values do
		inst:SetAttribute(k, v)
	end
end

local function snap(name: string, as: string?, report: { string })
	local live = StarterGui:FindFirstChild(name)
	if not live or not live:IsA("ScreenGui") then
		table.insert(report, name .. ": 만들어지지 않음")
		return
	end
	local copy = live:Clone()
	copy.Name = as or name
	copy.Enabled = ON[copy.Name] == true
	copy:SetAttribute(Root.PREVIEW_ATTR, true)
	copy.Parent = StarterGui
	table.insert(report, copy.Name .. ": ok")
end

local function dropLive(names: { string })
	for _, n in names do
		local g = StarterGui:FindFirstChild(n)
		if g and not g:GetAttribute(Root.PREVIEW_ATTR) then
			g:Destroy()
		end
	end
end

local function scene(report: { string }, name: string, fn: () -> ())
	table.insert(report, "시작 " .. name)
	local ok, err = pcall(fn)
	if not ok then
		table.insert(report, name .. " 실패: " .. tostring(err))
	end
end

local function run(): string
	assert(not RunService:IsRunning(), "Play 중에는 미리보기를 만들지 않는다")
	local report = Gallery.report
	for _, g in StarterGui:GetChildren() do
		if g:GetAttribute(Root.PREVIEW_ATTR) then
			g:Destroy()
		end
	end

	local worldBefore: { [Instance]: boolean } = {}
	for _, c in workspace:GetChildren() do
		worldBefore[c] = true
	end
	local state = Instance.new("Folder")
	state.Name = "ShelterState"
	setAll(state, DEMO_STATE)
	state:SetAttribute("DayStartAt", workspace:GetServerTimeNow() - 20)
	state:SetAttribute("Party", game:GetService("HttpService"):JSONEncode(DEMO_PARTY))
	state.Parent = ReplicatedStorage
	local me = Root.me()
	setAll(me, DEMO_ME)

	local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
	local fire = mockRemotes(Remotes)
	local ui = script.Parent

	scene(report, "HUD", function()
		require(ui.TimeHud).start()
		require(ui.NeedsHud).start()
		require(ui.Objective).start()
		local Speech = require(ui.Speech)
		Speech.start()
		Speech.say(
			"doyun",
			"1일차 첫날",
			"기계실 디젤은 스위치만 올리면 전력이 바로 차. 대신 매연 냄새가 방 안에 금방 퍼져.",
			999
		)
		Speech.say(
			"seoa",
			"관측소 07",
			"정오쯤 기온이 확 오를 거야. 바깥 열기가 심상치 않아.",
			999
		)
		-- 시작 전에 넣어 둔 값은 변경 신호가 없으니 한 번 바꿨다가 되돌려 화면을 갱신시킨다.
		for k, v in DEMO_STATE do
			state:SetAttribute(k, nil)
			state:SetAttribute(k, v)
		end
		task.wait(1.2)
		for _, n in { "TimeHud", "NeedsHud", "Objective", "Speech" } do
			snap(n, nil, report)
		end
		dropLive({ "TimeHud", "NeedsHud", "Objective", "Speech" })
	end)

	scene(report, "Gain", function()
		require(ui.Gain).start()
		task.wait(0.3)
		state:SetAttribute("Air", 83)
		task.wait(0.5)
		snap("Gain", nil, report)
		dropLive({ "Gain" })
	end)

	scene(report, "Choice", function()
		require(ui.Choice).start()
		fire("ChoiceOpen", {
			title = "남은 디젤 한 통",
			body = "전력이 바닥인데 기계실 구석에 디젤이 딱 한 통 남아 있어.",
			a = "디젤 붓고 발전",
			b = "기름 없이 수동 발전",
			seconds = 18,
		})
		task.wait(0.8)
		snap("Choice", "Choice_Open", report)
		fire(
			"ChoiceClose",
			"발전기가 힘차게 돌며 전력이 차올랐어. 대신 환기구로 매연이 번졌어."
		)
		task.wait(0.6)
		snap("Choice", "Choice_Result", report)
		dropLive({ "Choice" })
	end)

	scene(report, "Banner", function()
		require(ui.Banner).start()
		fire("Notice", "Breach")
		task.wait(0.7)
		snap("Banner", "Banner_Breach", report)
		dropLive({ "Banner" })
	end)

	scene(report, "Tuner", function()
		require(ui.Tuner).start()
		fire("TuneOpen")
		task.wait(0.8)
		snap("Tuner", nil, report)
		dropLive({ "Tuner" })
	end)

	scene(report, "Ending", function()
		require(ui.Ending).start()
		fire("Ending", "Endure", 7)
		task.wait(1.8)
		snap("Ending", nil, report)
		dropLive({ "Ending" })
	end)

	scene(report, "Debrief", function()
		require(ui.Debrief).start()
		fire("Ending", "Endure", 7)
		task.wait(0.8)
		snap("Debrief", nil, report)
		dropLive({ "Debrief" })
	end)

	scene(report, "SettingsPanel", function()
		local SettingsPanel = require(ui.SettingsPanel)
		SettingsPanel.start()
		SettingsPanel.toggle()
		task.wait(0.3)
		snap("SettingsPanel", nil, report)
		dropLive({ "SettingsPanel" })
	end)

	scene(report, "StoryCard", function()
		local StoryCard = require(ui.StoryCard)
		StoryCard.start()
		StoryCard.intro()
		task.wait(1.2)
		snap("StoryCard", nil, report)
		dropLive({ "StoryCard" })
	end)

	scene(report, "Lobby", function()
		local lobby = ui.Lobby
		local function host(name: string): ScreenGui
			local g = Instance.new("ScreenGui")
			g.Name = name
			g.ResetOnSpawn = false
			g.IgnoreGuiInset = true
			g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			g.Parent = StarterGui
			return g
		end
		local g1 = host("Lobby_Title")
		local title = require(lobby.Title).build(g1)
		title.Visible = true
		local g2 = host("Lobby_Party")
		local party, redraw = require(lobby.PartyPanel).build(g2, function() end, function() end)
		party.Visible = true
		redraw()
		local g3 = host("Lobby_Wardrobe")
		local wardrobe = require(lobby.Wardrobe).build(g3, function() end)
		wardrobe.Visible = true
		task.wait(0.8)
		for _, n in { "Lobby_Title", "Lobby_Party", "Lobby_Wardrobe" } do
			snap(n, nil, report)
		end
		dropLive({ "Lobby_Title", "Lobby_Party", "Lobby_Wardrobe" })
	end)

	-- 미리보기가 남기면 안 되는 것들을 치운다(Objective의 Highlight, Audio의 SixtyAudio 등).
	for _, c in workspace:GetChildren() do
		if not worldBefore[c] then
			c:Destroy()
		end
	end
	local fade = Lighting:FindFirstChild("EndFade")
	if fade then
		fade:Destroy()
	end
	state:Destroy()
	me:Destroy()
	for _, n in { "Remotes" } do
		local x = ReplicatedStorage:FindFirstChild(n)
		if x then
			x:Destroy()
		end
	end
	return table.concat(report, "\n")
end

function Gallery.run(): string
	local shared = ReplicatedStorage.Shared
	local copy = shared:Clone()
	shared.Name = "SharedOriginal"
	copy.Name = "Shared"
	copy.Parent = ReplicatedStorage
	local ok, res = pcall(run)
	copy:Destroy()
	shared.Name = "Shared"
	assert(ok, res)
	return res
end

return Gallery
