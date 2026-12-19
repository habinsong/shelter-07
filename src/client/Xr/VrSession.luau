--!strict
-- 게임 속 VR 헤드셋 세션: 카메라를 가상 세계로 옮기고, 끝나면 돌아온다.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Audio = require(script.Parent.Parent.Senses.Audio)
local Haptics = require(script.Parent.Parent.Senses.Haptics)

local VrSession = {}
local player = Players.LocalPlayer
local fade = Instance.new("ColorCorrectionEffect")
fade.Name = "VrFade"
fade.Brightness = 0
fade.Parent = Lighting

local active = false
local sessionId = 0
local saved: { type: Enum.CameraType, ambient: Color3, outdoor: Color3, exposure: number, clock: number, brightness: number }?
local soundHandle: Instance?
local conn: RBXScriptConnection?

local function tween(brightness: number, t: number)
	TweenService:Create(fade, TweenInfo.new(t), { Brightness = brightness }):Play()
end

local function leave()
	if not active then
		return
	end
	active = false
	Audio.play2D("ArScan", 0.4)
	tween(-1, 0.4)
	task.wait(0.45)
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if soundHandle then
		soundHandle:Destroy()
		soundHandle = nil
	end
	local cam = workspace.CurrentCamera
	if saved and cam then
		cam.CameraType = saved.type
		Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.ExposureCompensation =
			saved.ambient, saved.outdoor, saved.exposure
		Lighting.ClockTime, Lighting.Brightness = saved.clock, saved.brightness
	end
	saved = nil
	tween(0, 0.6)
end

local function enter(world: string, spot: CFrame, seconds: number)
	local cam = workspace.CurrentCamera
	if active or not cam then
		return
	end
	active = true
	sessionId += 1
	local myId = sessionId
	Audio.play2D("ArScan", 0.45)
	tween(-1, 0.4)
	task.wait(0.45)
	if not active or sessionId ~= myId then
		tween(0, 0.3)
		return
	end
	saved = {
		type = cam.CameraType,
		ambient = Lighting.Ambient,
		outdoor = Lighting.OutdoorAmbient,
		exposure = Lighting.ExposureCompensation,
		clock = Lighting.ClockTime,
		brightness = Lighting.Brightness,
	}
	cam.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		cam.CFrame = spot * CFrame.Angles(math.sin(t * 0.35) * 0.04, math.sin(t * 0.21) * 0.08, 0)
		-- 서버가 방 조명 값을 덮어쓰므로 가상 세계 동안 매 프레임 밝게 유지
		Lighting.Ambient = Color3.fromHex(if world == "Night" then "5A6C86" else "A9B8B0")
		Lighting.OutdoorAmbient = Lighting.Ambient
		Lighting.ExposureCompensation = 0.3
		-- 숲과 바다는 낮 하늘, 별밤은 밤하늘
		Lighting.ClockTime = if world == "Night" then 0 else 14
		Lighting.Brightness = if world == "Night" then 0 else 2
	end)
	soundHandle = Audio.play2D(world, 0.8, true)
	Haptics.play("Sway")
	tween(0, 0.8)
	task.delay(seconds - 1, function()
		if active and sessionId == myId then
			tween(-1, 0.8)
		end
	end)
end

function VrSession.cancel()
	if active then
		Remotes.get("VrExit"):FireServer()
	end
end

function VrSession.start()
	Remotes.get("VrEnter").OnClientEvent:Connect(enter)
	Remotes.get("VrExit").OnClientEvent:Connect(function()
		leave()
	end)
end

return VrSession
