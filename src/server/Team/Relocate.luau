--!strict
-- 이 서버에서 시작할 수 없는 사람을 같은 장소의 새 서버로 보낸다.
-- 한 서버는 한 판만 돌리므로, 판이 진행 중이거나 파티에 자리가 없으면 새 서버에서 바로 파티를 연다.
-- 멀티를 고른 사람은 잠시 같은 서버로 모으고, 싱글은 늘 따로 보낸다.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

local Relocate = {}

local GROUP_SIZE = 4
local GROUP_SECONDS = 120 -- 마지막 사람을 보낸 뒤 이 시간이 지나면 다음 사람은 새 묶음
local MAX_TRY = 3
local RETRY_DELAY = 1
local FLOOD_DELAY = 15
local GIVE_UP_SECONDS = 60

type Job = { mode: string, id: string, try: number, waiting: boolean }

local moving: { [Player]: Job } = {}
local group = { id = "", count = 0, lastAt = 0 }
local tell: (p: Player, text: string) -> ()

local function pickServer(mode: string): string
	if mode == "Single" then
		return HttpService:GenerateGUID(false)
	end
	local now = os.clock()
	if group.id == "" or group.count >= GROUP_SIZE or now - group.lastAt > GROUP_SECONDS then
		group = { id = HttpService:GenerateGUID(false), count = 0, lastAt = now }
	end
	group.count += 1
	group.lastAt = now
	return group.id
end

local attempt: (p: Player) -> ()

local function failed(p: Player, why: string, wait: number)
	local job = moving[p]
	if not job or job.waiting then
		return
	end
	if job.try >= MAX_TRY then
		warn(("[Relocate] %s"):format(why))
		moving[p] = nil
		tell(p, "이동 실패, 버튼을 다시 눌러 시도")
		return
	end
	job.waiting = true
	task.delay(wait, attempt, p)
end

function attempt(p: Player)
	local job = moving[p]
	if not job then
		return
	end
	job.waiting = false
	job.try += 1
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = job.id
	options:SetTeleportData({ mode = job.mode })
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { p }, options)
	end)
	if not ok then
		failed(p, tostring(err), RETRY_DELAY)
	end
end

function Relocate.isMoving(p: Player): boolean
	return moving[p] ~= nil
end

function Relocate.send(p: Player, mode: string)
	if moving[p] then
		return
	end
	local job: Job = { mode = mode, id = pickServer(mode), try = 0, waiting = false }
	moving[p] = job
	tell(p, "새 서버로 이동 중")
	-- 실패 신호도 없이 남아 있으면 버튼을 다시 쓸 수 있게 푼다.
	task.delay(GIVE_UP_SECONDS, function()
		if moving[p] == job then
			job.try = MAX_TRY
			job.waiting = false
			failed(p, "시간 초과", 0)
		end
	end)
	attempt(p)
end

-- 다른 서버에서 옮겨 온 사람이 고른 방식. 직접 들어온 사람은 nil.
function Relocate.arrivalMode(p: Player): string?
	local data: any = p:GetJoinData().TeleportData
	local mode = if typeof(data) == "table" then data.mode else nil
	return if mode == "Single" or mode == "Multi" then mode else nil
end

function Relocate.start(notify: (p: Player, text: string) -> ())
	tell = notify
	TeleportService.TeleportInitFailed:Connect(function(p: Instance, result: Enum.TeleportResult, message: string)
		local job = moving[p :: Player]
		if not job then
			return
		end
		if result == Enum.TeleportResult.GameFull then
			group.id = ""
			job.id = pickServer(job.mode)
		end
		failed(
			p :: Player,
			("%s: %s"):format(result.Name, message),
			if result == Enum.TeleportResult.Flooded then FLOOD_DELAY else RETRY_DELAY
		)
	end)
	Players.PlayerRemoving:Connect(function(p: Player)
		moving[p] = nil
	end)
end

return Relocate
