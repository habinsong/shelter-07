--!strict
-- 게임 속 VR 헤드셋. 앉은 동안 몸은 은신처에 남고, 이벤트가 오면 깨운다.
local Ctx = require(script.Parent.Parent.Core.Context)
local State = require(script.Parent.Parent.Needs.State)
local Build = require(script.Parent.Parent.World.Build)
local Models = require(script.Parent.Parent.World.Models)
local Layout = require(script.Parent.Parent.World.Layout)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local RitualBase = require(script.Parent.Parent.Healing.RitualBase)
local VrWorld = require(script.Parent.VrWorld)
local Balance = Ctx.Balance

local VrService = {}
local sessions: { [Player]: number } = {}
local counter = 0
local uses = 0

local function freeze(p: Player, on: boolean)
	local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = if on then 0 else 16
		hum.JumpHeight = if on then 0 else 7.2
	end
end

local function finish(p: Player, tok: number, completed: boolean)
	if sessions[p] ~= tok then
		return
	end
	sessions[p] = nil
	p:SetAttribute("InVr", false)
	if not p:GetAttribute("Downed") then
		freeze(p, false)
	end
	Ctx.Remotes.get("VrExit"):FireClient(p)
	if completed then
		RitualBase.perform(p, "Vr", Balance.Ritual.Vr.calm)
	end
end

function VrService.enter(p: Player)
	if sessions[p] or p:GetAttribute("Downed") or not State.get("RunActive") then
		return
	end
	counter += 1
	uses += 1
	local tok = counter
	local world = VrWorld.names[(uses - 1) % #VrWorld.names + 1]
	sessions[p] = tok
	p:SetAttribute("InVr", true)
	freeze(p, true)
	Ctx.Remotes.get("VrEnter"):FireClient(p, world, VrWorld.spot(world), Balance.Vr.seconds)
	task.delay(Balance.Vr.seconds, finish, p, tok, true)
end

function VrService.eject(p: Player)
	local tok = sessions[p]
	if tok then
		finish(p, tok, false)
	end
end

function VrService.ejectAll()
	for p, tok in table.clone(sessions) do
		finish(p, tok, false)
	end
end

function VrService.build(parent: Model)
	VrWorld.build()
	local m = Build.model(parent, "VrCorner")
	-- 책상은 동쪽 벽에 붙이고(사용자 쪽이 서쪽), 의자는 책상을 마주 본다. 기기는 책상 위에 놓는다.
	local deskCF = Layout.at("Vr", 9.9, 0, 2.0) * CFrame.Angles(0, math.pi / 2, 0)
	Models.spawn(m, "Desk", deskCF)
	Models.hitbox(parent.Collision, "DeskHit", Vector3.new(3.0, 2.9, 8.2), Layout.at("Vr", 9.9, 1.45, 2.0))
	Models.spawn(m, "VrChair", Layout.at("Vr", 6.1, 0, 2.0) * CFrame.Angles(0, -math.pi / 2, 0))
	Models.hitbox(parent.Collision, "VrChairHit", Vector3.new(3.4, 3.2, 3.0), Layout.at("Vr", 6.1, 1.6, 2.0))
	local head =
		Models.mesh(Models.spawn(m, "VrHeadset", deskCF * CFrame.new(-2.9, 2.9, 0.1)), "VrHeadset_HeadsetShell")
	StationBase.attach(head, {
		action = "헤드셋",
		hold = 1.5,
		onTrigger = function(p)
			VrService.enter(p)
		end,
	})
	if game:GetService("RunService"):IsRunning() then
		Ctx.Remotes.get("VrExit").OnServerEvent:Connect(function(p)
			if sessions[p] then
				finish(p, sessions[p], false)
			end
		end)
	end
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		sessions[p] = nil
	end)
end

return VrService
