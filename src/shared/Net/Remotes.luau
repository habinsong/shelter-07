--!strict
-- 서버가 RemoteEvent를 만들고 클라이언트는 이름으로 찾는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"Cue",
	"Phase",
	"Notice",
	"Ending",
	"VrEnter",
	"VrExit",
	"LobbyAction",
	"ChoiceOpen",
	"ChoiceVote",
	"ChoiceClose",
	"TuneOpen",
	"TuneResult",
}

local Remotes = {}
local folder: Folder

-- 편집 모드 미리보기(World/Preview)도 서버처럼 만든다. 클라이언트는 Play에서만 돈다.
if RunService:IsServer() or not RunService:IsRunning() then
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, n in NAMES do
		if not folder:FindFirstChild(n) then
			local r = Instance.new("RemoteEvent")
			r.Name = n
			r.Parent = folder
		end
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

function Remotes.get(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

return Remotes
