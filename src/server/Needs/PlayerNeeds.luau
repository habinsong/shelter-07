--!strict
-- 개인 체력/평온/기절. 속성은 Player에 복제된다.
local Players = game:GetService("Players")
local Ctx = require(script.Parent.Parent.Core.Context)
local State = require(script.Parent.State)
local Balance = Ctx.Balance

local PlayerNeeds = {}
PlayerNeeds.Depleted = Ctx.Signal.new() -- (player, needName)

local function alive(): { Player }
	local list = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("InRun") then
			table.insert(list, p)
		end
	end
	return list
end

function PlayerNeeds.participants(): { Player }
	return alive()
end

function PlayerNeeds.init(p: Player)
	p:SetAttribute("Health", Balance.Player.Health)
	p:SetAttribute("Calm", Balance.Player.Calm)
	p:SetAttribute("Downed", false)
end

local function setHumanoidFrozen(p: Player, frozen: boolean)
	local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = if frozen then 0 else 16
		hum.JumpHeight = if frozen then 0 else 7.2
		hum.Sit = frozen
	end
end

-- 기절한 채 캐릭터가 새로 생겨도(초기화 등) 걸어 다니지 못하게 다시 묶는다.
function PlayerNeeds.reapply(p: Player)
	if p:GetAttribute("Downed") == true then
		setHumanoidFrozen(p, true)
	end
end

local function add(p: Player, key: string, amount: number)
	if not p:GetAttribute("InRun") or not State.get("RunActive") then
		return
	end
	local value = math.clamp((p:GetAttribute(key) or 0) + amount, 0, 100)
	p:SetAttribute(key, value)
	if value == 0 then
		PlayerNeeds.Depleted:Fire(p, key)
	end
end

function PlayerNeeds.addCalm(p: Player, amount: number)
	add(p, "Calm", amount)
end

function PlayerNeeds.addHealth(p: Player, amount: number)
	add(p, "Health", amount)
end

function PlayerNeeds.revive(p: Player)
	if not p:GetAttribute("Downed") then
		return
	end
	p:SetAttribute("Downed", false)
	p:SetAttribute("Health", Balance.DownedReviveHealth)
	setHumanoidFrozen(p, false)
end

-- 평균 평온(참가자 기준). 이벤트 피해 배율 계산에 쓴다.
function PlayerNeeds.averageCalm(): number
	local list, sum = alive(), 0
	if #list == 0 then
		return 0
	end
	for _, p in list do
		sum += p:GetAttribute("Calm") or 0
	end
	return sum / #list
end

-- 평온이 높을수록 이벤트가 약해지고(0.7 ~ 1.3), 탄소가 쌓일수록 세진다(최대 1 + pressure 배).
function PlayerNeeds.eventScale(): number
	local calm = 1.3 - 0.6 * (PlayerNeeds.averageCalm() / 100)
	return calm * (1 + Balance.Climate.pressure * (State.get("Carbon") or 0) / 100)
end

function PlayerNeeds.step(dt: number, dark: boolean)
	local drain = if dark then Balance.Player.DarkCalmDrainPerSec else Balance.Player.CalmDrainPerSec
	local shortage = Balance.Shortage
	local count = 0
	for name in shortage.needs do
		local value = State.get(name)
		if value ~= nil and value < shortage.threshold then
			count += 1
		end
	end
	local damage = (shortage.damagePerSec[count] or 0) * dt
	for _, p in alive() do
		if not p:GetAttribute("Downed") then
			PlayerNeeds.addCalm(p, -drain * dt)
			if damage > 0 then
				PlayerNeeds.addHealth(p, -damage)
			end
		end
	end
end

function PlayerNeeds.resetAll()
	for _, p in Players:GetPlayers() do
		PlayerNeeds.init(p)
		setHumanoidFrozen(p, false)
	end
end

return PlayerNeeds
