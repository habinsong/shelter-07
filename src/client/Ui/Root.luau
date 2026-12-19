--!strict
-- UI가 붙는 곳과 "나"를 정한다.
-- Play: PlayerGui와 LocalPlayer. 편집 모드 미리보기(Ui/Gallery): StarterGui와 데모용 폴더.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Root = {}

-- 미리보기로 만든 ScreenGui에 붙이는 표시. Play에서는 클라이언트 시작 때 지운다.
Root.PREVIEW_ATTR = "EditPreview"
Root.DEMO_PLAYER = "UiPreviewPlayer"

-- 편집 모드에도 LocalPlayer가 있지만 PlayerGui는 없다. 실행 중인지로 가른다.
local function playing(): boolean
	return RunService:IsRunning() and Players.LocalPlayer ~= nil
end

function Root.gui(): Instance
	if playing() then
		return Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	return StarterGui
end

function Root.me(): Instance
	if playing() then
		return Players.LocalPlayer
	end
	local demo = ReplicatedStorage:FindFirstChild(Root.DEMO_PLAYER)
	if not demo then
		demo = Instance.new("Folder")
		demo.Name = Root.DEMO_PLAYER
		demo.Parent = ReplicatedStorage
	end
	return demo
end

function Root.userId(): number
	return if playing() then Players.LocalPlayer.UserId else 1
end

-- Play 때 StarterGui에서 복제돼 들어온 미리보기를 지운다. 진짜 UI는 각 모듈이 새로 만든다.
function Root.clearPreview()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local function drop(g: Instance)
		if g:GetAttribute(Root.PREVIEW_ATTR) then
			-- ChildAdded 안에서는 부모를 바꿀 수 없어서 한 프레임 미룬다.
			task.defer(g.Destroy, g)
		end
	end
	pg.ChildAdded:Connect(drop)
	for _, g in pg:GetChildren() do
		drop(g)
	end
end

return Root
