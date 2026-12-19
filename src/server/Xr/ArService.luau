--!strict
-- 게임 속 AR 렌즈. 고리에서 쓰고 벗는다. 켜진 동안 클라이언트가 표시 층을 그린다.
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local Build = require(script.Parent.Parent.World.Build)
local Models = require(script.Parent.Parent.World.Models)
local Layout = require(script.Parent.Parent.World.Layout)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local Balance = Ctx.Balance.Ar

local ArService = {}
local tokens: { [Player]: number } = {}

local function off(p: Player, tok: number, timeout: boolean)
	if tokens[p] ~= tok then
		return
	end
	tokens[p] = nil
	p:SetAttribute("ArOn", false)
	if timeout then
		p:SetAttribute("ArCooling", true)
		task.delay(Balance.rechargeSeconds, function()
			p:SetAttribute("ArCooling", false)
		end)
	end
end

function ArService.toggle(p: Player)
	if tokens[p] then
		off(p, tokens[p], false)
		return
	end
	if p:GetAttribute("ArCooling") then
		return
	end
	local tok = (os.clock() * 1000) // 1
	tokens[p] = tok
	p:SetAttribute("ArOn", true)
	task.delay(Balance.onSeconds, off, p, tok, true)
end

function ArService.resetAll()
	table.clear(tokens)
	for _, p in game:GetService("Players"):GetPlayers() do
		p:SetAttribute("ArOn", false)
		p:SetAttribute("ArCooling", false)
	end
end

function ArService.build(parent: Model)
	local m = Build.model(parent, "ArHook")
	Models.spawn(m, "ArBoard", Layout.at("Vr", -6, 2.6, 10))
	-- 고글은 VR 책상 위, 컴퓨터 왼쪽에 놓인다(VrService가 책상을 놓는다).
	local deskCF = Layout.at("Vr", 9.9, 0, 2.0) * CFrame.Angles(0, math.pi / 2, 0)
	local lens = Models.mesh(Models.spawn(m, "ArGoggles", deskCF * CFrame.new(2.9, 2.9, 0.1)), "ArGoggles_HeadsetShell")
	StationBase.attach(lens, {
		action = "렌즈",
		hold = 0.5,
		onTrigger = function(p)
			ArService.toggle(p)
			Cues.to(p, "ArScan")
		end,
	})
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		tokens[p] = nil
	end)
end

return ArService
