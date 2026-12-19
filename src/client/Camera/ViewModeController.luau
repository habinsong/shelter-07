--!strict
-- 1인칭/3인칭 전환. 기본 카메라 스크립트는 건드리지 않고 CameraMode와 줌 범위만 바꾼다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ViewMode = {}
local player = Players.LocalPlayer
local mode: "First" | "Third" = "Third"

function ViewMode.get()
	return mode
end

local function apply()
	local cam = workspace.CurrentCamera
	if mode == "First" then
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 0.5
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	else
		player.CameraMode = Enum.CameraMode.Classic
		-- Max를 먼저 넓힌 뒤 Min을 올려야 0.5로 잘리지 않고 3인칭 거리로 즉시 물러난다.
		player.CameraMaxZoomDistance = 9
		player.CameraMinZoomDistance = 6.5
		RunService.RenderStepped:Once(function()
			if mode == "Third" then
				player.CameraMinZoomDistance = 3
			end
		end)
	end
	if cam then
		cam.FieldOfView = if mode == "First" then 78 else 66
		TweenService:Create(cam, TweenInfo.new(0.25), { FieldOfView = if mode == "First" then 74 else 70 }):Play()
	end
	player:SetAttribute("ViewMode", mode)
end

function ViewMode.set(m: "First" | "Third")
	mode = m
	apply()
end

function ViewMode.toggle()
	if player:GetAttribute("InVr") == true then
		return
	end
	ViewMode.set(if mode == "First" then "Third" else "First")
end

function ViewMode.start()
	apply()
end

return ViewMode
