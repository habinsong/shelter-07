--!strict
-- 로비 파티: 싱글/멀티 선택, 방장 설정(난이도, 일수, 인원 2~4), 준비, 시작.
-- 방장은 파티에 가장 먼저 들어온 사람이다. 방장이 나가면 다음 사람이 이어받는다.
-- 이 서버에 자리가 없으면(판 진행 중, 솔로 방, 인원 초과) Relocate가 새 서버로 보낸다.
-- 상태는 ShelterState.Party(JSON)로 복제하고, 클라이언트 요청은 LobbyAction 하나로 받는다.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Ctx = require(script.Parent.Parent.Core.Context)
local State = require(script.Parent.Parent.Needs.State)
local Specialty = require(script.Parent.Specialty)
local Look = require(script.Parent.Look)
local Relocate = require(script.Parent.Relocate)
local Balance = Ctx.Balance

local Party = {}

local MIN_MULTI, MAX_MULTI = 2, 4

local order: { Player } = {}
local ready: { [Player]: boolean } = {}
local settings = { mode = "Multi", max = MAX_MULTI, difficulty = "Normal", days = Balance.ShortDays }
local onStart: (days: number, difficulty: string, members: { Player }) -> ()

local function indexOf(p: Player): number?
	return table.find(order, p)
end

local function canStart(): boolean
	local need = if settings.mode == "Single" then 1 else MIN_MULTI
	if #order < need then
		return false
	end
	for i = 2, #order do
		if not ready[order[i]] then
			return false
		end
	end
	return true
end

local function publish()
	local members = {}
	for i, p in order do
		table.insert(members, {
			id = p.UserId,
			name = p.DisplayName,
			ready = i == 1 or ready[p] == true,
			host = i == 1,
			spec = p:GetAttribute("Specialty"),
		})
	end
	State.set(
		"Party",
		HttpService:JSONEncode({
			mode = settings.mode,
			max = settings.max,
			difficulty = settings.difficulty,
			days = settings.days,
			canStart = canStart(),
			members = members,
		})
	)
	for _, p in Players:GetPlayers() do
		p:SetAttribute("InParty", indexOf(p) ~= nil)
		p:SetAttribute("IsHost", order[1] == p)
	end
end

local function reset()
	settings = { mode = "Multi", max = MAX_MULTI, difficulty = "Normal", days = Balance.ShortDays }
end

local function tell(p: Player, text: string)
	p:SetAttribute("LobbyNote", text .. "|" .. tostring(os.clock()))
end

local function leave(p: Player)
	local i = indexOf(p)
	if not i then
		return
	end
	table.remove(order, i)
	ready[p] = nil
	p:SetAttribute("Specialty", nil)
	if #order == 0 then
		reset()
	end
	publish()
end

-- 지금 이 서버에서 고른 방식으로 파티에 들어갈 수 있는가
local function canSeat(mode: string): boolean
	if State.get("Phase") ~= "Lobby" then
		return false
	end
	return #order == 0 or (mode == "Multi" and settings.mode == "Multi" and #order < settings.max)
end

local function join(p: Player, arg: any)
	if indexOf(p) or Relocate.isMoving(p) then
		return
	end
	local mode = if arg == "Single" then "Single" else "Multi"
	if not canSeat(mode) then
		Relocate.send(p, mode)
		return
	end
	if #order == 0 then
		settings.mode = mode
		settings.max = if mode == "Single" then 1 else MAX_MULTI
	end
	table.insert(order, p)
	ready[p] = false
	publish()
end

local function hostOnly(p: Player): boolean
	return order[1] == p
end

local ACTIONS: { [string]: (p: Player, a: any) -> () } = {
	join = join,
	leave = function(p)
		leave(p)
	end,
	mode = function(p, a)
		if hostOnly(p) and #order == 1 and (a == "Single" or a == "Multi") then
			settings.mode = a
			settings.max = if a == "Single" then 1 else MAX_MULTI
			publish()
		end
	end,
	max = function(p, a)
		if hostOnly(p) and settings.mode == "Multi" and typeof(a) == "number" then
			local n = math.floor(a)
			if n >= math.max(MIN_MULTI, #order) and n <= MAX_MULTI then
				settings.max = n
				publish()
			end
		end
	end,
	difficulty = function(p, a)
		if hostOnly(p) and typeof(a) == "string" and Balance.Difficulty[a] then
			settings.difficulty = a
			publish()
		end
	end,
	days = function(p, a)
		if hostOnly(p) and (a == Balance.ShortDays or a == Balance.FullDays) then
			settings.days = a
			publish()
		end
	end,
	ready = function(p)
		if indexOf(p) and not hostOnly(p) then
			ready[p] = not ready[p]
			publish()
		end
	end,
	specialty = function(p, a)
		if indexOf(p) and typeof(a) == "string" then
			Specialty.set(p, a)
			publish()
		end
	end,
	look = function(p, a)
		if typeof(a) == "table" then
			local field = (a :: any).field
			if typeof(field) == "string" then
				Look.set(p, field, (a :: any).index)
			end
		end
	end,
	start = function(p)
		if not hostOnly(p) or State.get("Phase") ~= "Lobby" then
			return
		end
		if not canStart() then
			tell(p, "모든 팀원이 준비되면 출발")
			return
		end
		local members = table.clone(order)
		onStart(settings.days, settings.difficulty, members)
	end,
}

function Party.start(startRun: (days: number, difficulty: string, members: { Player }) -> ())
	onStart = startRun
	Relocate.start(tell)
	Ctx.Remotes.get("LobbyAction").OnServerEvent:Connect(function(p: Player, kind: any, arg: any)
		-- 판이 도는 중에도 첫 화면의 참가 요청은 받아서 새 서버로 보낸다.
		if typeof(kind) ~= "string" or (kind ~= "join" and State.get("Phase") ~= "Lobby") then
			return
		end
		local fn = ACTIONS[kind]
		if fn then
			fn(p, arg)
		end
	end)
	Players.PlayerRemoving:Connect(leave)
	-- 판이 끝나 로비로 돌아오면 준비 표시를 지운다.
	State.folder():GetAttributeChangedSignal("Phase"):Connect(function()
		if State.get("Phase") == "Lobby" then
			for p in ready do
				ready[p] = false
			end
			publish()
		end
	end)
	publish()
	-- 새 서버로 옮겨 온 사람은 고른 방식 그대로 파티 화면에서 이어 간다.
	local function arrive(p: Player)
		local mode = Relocate.arrivalMode(p)
		if mode and canSeat(mode) then
			join(p, mode)
		end
	end
	Players.PlayerAdded:Connect(arrive)
	for _, p in Players:GetPlayers() do
		arrive(p)
	end
end

return Party
