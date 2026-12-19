--!strict
-- Audio API 래퍼: AudioPlayer -> Wire -> AudioEmitter(3D) / AudioDeviceOutput(2D).
-- 카탈로그 id가 비어 있으면 조용히 건너뛴다.
local Players = game:GetService("Players")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GROUP = "Shelter"
local Catalog = require(ReplicatedStorage.Shared.Config.AudioCatalog)
local Settings = require(script.Parent.Settings)

local Audio = {}
local root = Instance.new("Folder")
root.Name = "SixtyAudio"
root.Parent = workspace

local function asset(key: string): string?
	local id = (Catalog :: any)[key]
	if typeof(id) == "string" and id ~= "" then
		return id
	end
	return nil
end

local function wire(src: Instance, dst: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance = src
	w.TargetInstance = dst
	w.Parent = src
end

-- 재생 중인 소리와 기준 음량. 설정에서 소리를 바꾸면 이미 나고 있는 소리에도 바로 반영한다.
local live: { [AudioPlayer]: number } = {}

function Audio.setVolume(p: AudioPlayer, volume: number)
	live[p] = volume
	p.Volume = volume * Settings.sound
end

Settings.onChange(function()
	for p, volume in live do
		p.Volume = volume * Settings.sound
	end
end)

local function makePlayer(id: string, volume: number, looped: boolean, parent: Instance): AudioPlayer
	local p = Instance.new("AudioPlayer")
	p.Asset = id
	p.Looping = looped
	p.Parent = parent
	Audio.setVolume(p, volume)
	p.Destroying:Connect(function()
		live[p] = nil
	end)
	return p
end

function Audio.play2D(key: string, volume: number?, looped: boolean?): Instance?
	local id = asset(key)
	if not id then
		return nil
	end
	local holder = Instance.new("Folder")
	holder.Parent = root
	local p = makePlayer(id, volume or 0.6, looped or false, holder)
	local out = Instance.new("AudioDeviceOutput")
	out.Parent = holder
	wire(p, out)
	p:Play()
	if not looped then
		Debris:AddItem(holder, 20)
	end
	return holder
end

-- 생활음은 방 안에서, 사고음은 거주실에서 방향을 찾을 수 있는 거리까지 들린다.
local nearby: { [string]: boolean } = { LampHum = true, Clockwork = true, Duct = true, Hearth = true, Purr = true }
local far: { [string]: boolean } = { Drip = true, Inrush = true, PressureLeak = true, Fracture = true, Wind = true, Collapse = true }

function Audio.playAt(key: string, at: Vector3 | BasePart, volume: number?, looped: boolean?, startAt: number?): Instance?
	local id = asset(key)
	if not id then
		return nil
	end
	local part: BasePart
	local temp = false
	if typeof(at) == "Vector3" then
		part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.Transparency = true, false, false, 1
		part.Size = Vector3.one
		part.Position = at
		part.Parent = root
		temp = true
	else
		part = at
	end
	-- AudioEmitter의 직계 부모가 공간 좌표를 가져야 한다.
	local em = Instance.new("AudioEmitter")
	em.Name = key
	em.AudioInteractionGroup = GROUP
	local distance = if nearby[key] then 28 elseif far[key] then 90 else 54
	em:SetDistanceAttenuation({ [0] = 1, [8] = 1, [distance * 0.6] = 0.32, [distance] = 0 } :: any)
	em.Parent = part
	local p = makePlayer(id, volume or 0.7, looped or false, em)
	wire(p, em)
	if startAt then
		p.TimePosition = startAt
	end
	p:Play()
	if not looped then
		Debris:AddItem(if temp then part else em, 20)
	end
	return if temp then part else em
end

-- 전용 그룹으로 기본 음성 채팅 리스너와 중복 재생을 피한다. UI와 VR 음악은 이 경로를 거치지 않는다.
local function listen()
	local eq = Instance.new("AudioEqualizer")
	eq.Parent = root
	local reverb = Instance.new("AudioReverb")
	reverb.DecayTime = 0.68
	reverb.DryLevel = 0
	reverb.WetLevel = -18
	reverb.Parent = root
	local out = Instance.new("AudioDeviceOutput")
	out.Parent = root
	wire(eq, reverb)
	wire(reverb, out)

	-- 카메라가 교체되면 이전 리스너와 그 Wire도 함께 교체한다.
	local listener: AudioListener?
	local function follow()
		if listener then
			listener:Destroy()
			listener = nil
		end
		local camera = workspace.CurrentCamera
		if camera then
			local current = Instance.new("AudioListener")
			current.AudioInteractionGroup = GROUP
			current.Parent = camera
			wire(current, eq)
			listener = current
		end
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(follow)
	follow()

	local me = Players.LocalPlayer
	local function sync()
		local calm = if me:GetAttribute("InRun") then me:GetAttribute("Calm") or 70 else 70
		eq.HighGain = -6 * math.clamp(1 - calm / 45, 0, 1)
	end
	me:GetAttributeChangedSignal("Calm"):Connect(sync)
	me:GetAttributeChangedSignal("InRun"):Connect(sync)
	sync()
end

function Audio.start()
	listen()
	-- 첫 재생 지연을 줄이기 위해 AudioPlayer 인스턴스로 카탈로그 음원을 비동기 프리로드한다.
	task.spawn(function()
		local tmp = {}
		for _, id in Catalog :: any do
			if typeof(id) == "string" and id ~= "" then
				local ap = Instance.new("AudioPlayer")
				ap.Asset = id
				table.insert(tmp, ap)
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(tmp)
		end)
		for _, ap in tmp do
			ap:Destroy()
		end
	end)
end

return Audio
