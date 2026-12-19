--!strict
-- 로비 화면 흐름: 첫 화면(Title) -> 파티 패널 -> 옷장. 판이 시작되면 파티원에게서 모두 사라진다.
-- 파티에 없는 사람은 판이 도는 중에도 첫 화면을 보고, 고르면 새 서버로 옮겨 간다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local StoryCard = require(script.Parent.Parent.StoryCard)
local Title = require(script.Parent.Title)
local PartyPanel = require(script.Parent.PartyPanel)
local Wardrobe = require(script.Parent.Wardrobe)
local Root = require(script.Parent.Parent.Root)

local Flow = {}

function Flow.start()
	local me = Root.me()
	local gui = Instance.new("ScreenGui")
	gui.Name = "LobbyUi"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 7
	gui.Parent = Root.gui()
	local state = ReplicatedStorage:WaitForChild("ShelterState")

	local title = Title.build(gui)
	local wardrobeOpen = false
	local wardrobe: Frame
	local party: Frame
	local redraw: () -> ()
	local seenIntro = false

	local function sync()
		local inLobby = state:GetAttribute("Phase") == "Lobby"
		local joined = me:GetAttribute("InParty") == true
		title.Visible = not joined
		party.Visible = inLobby and joined and not wardrobeOpen
		wardrobe.Visible = inLobby and joined and wardrobeOpen
		if not (inLobby and joined) then
			wardrobeOpen = false
		end
		if inLobby and joined and not seenIntro then
			seenIntro = true
			StoryCard.intro()
		end
		if party.Visible then
			redraw()
		end
	end

	wardrobe = Wardrobe.build(gui, function()
		wardrobeOpen = false
		sync()
	end)
	party, redraw = PartyPanel.build(gui, function()
		wardrobeOpen = true
		sync()
	end, function()
		Remotes.get("LobbyAction"):FireServer("leave")
	end)

	state:GetAttributeChangedSignal("Phase"):Connect(sync)
	me:GetAttributeChangedSignal("InParty"):Connect(sync)
	sync()
end

return Flow
