--!strict
-- 편집 모드에서 대피소·VR 월드를 미리 만든다. Studio 명령창에서 호출한다:
--   require(game.ServerScriptService.Server.World.Preview).run()
-- 이 모듈이 이미 불려 갔다면(require 캐시) 서버 폴더를 복제해서 그쪽 Preview를 부른다.
--
-- require 캐시 때문에 코드를 고쳐도 옛 모듈이 쓰이므로, 서버·공유 폴더를 복제해서 새로 불러온다.
-- 빌더가 만드는 Remotes·ShelterState는 Play 때 다시 만들어지므로 저장본에 남기지 않는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Preview = {}

local TRANSIENT = { "Remotes", "ShelterState" }

local function build(server: Instance)
	local shared = ReplicatedStorage.Shared
	local copy = shared:Clone()
	shared.Name = "SharedOriginal"
	copy.Name = "Shared"
	copy.Parent = ReplicatedStorage
	local ok, err = pcall(function()
		require((server :: any).World.Assemble).build()
	end)
	copy:Destroy()
	shared.Name = "Shared"
	assert(ok, err)
end

function Preview.run(): number
	assert(not RunService:IsRunning(), "Play 중에는 미리보기를 만들지 않는다")
	local had: { [string]: boolean } = {}
	for _, name in TRANSIENT do
		had[name] = ReplicatedStorage:FindFirstChild(name) ~= nil
	end
	local original = script.Parent.Parent
	local server = original:Clone()
	server.Name = "ServerPreviewTmp"
	server.Parent = original.Parent
	local ok, err = pcall(build, server)
	server:Destroy()
	for _, name in TRANSIENT do
		local made = ReplicatedStorage:FindFirstChild(name)
		if made and not had[name] then
			made:Destroy()
		end
	end
	assert(ok, err)
	local count = 0
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

return Preview
