--!strict
-- Audio API 래퍼: AudioPlayer -> Wire -> AudioEmitter(3D) / AudioDeviceOutput(2D).
-- 카탈로그 id가 비어 있으면 조용히 건너뛴다.
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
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

local function makePlayer(id: string, volume: number, looped: boolean, parent: Instance): AudioPlayer
	local p = Instance.new("AudioPlayer")
	p.Asset = id
	p.Volume = volume * Settings.intensity * 1.4
	p.Looping = looped
	p.Parent = parent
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

function Audio.playAt(key: string, at: Vector3 | BasePart, volume: number?, looped: boolean?): Instance?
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
	local holder = Instance.new("Folder")
	holder.Name = "Sfx"
	holder.Parent = part
	local p = makePlayer(id, volume or 0.7, looped or false, holder)
	local em = Instance.new("AudioEmitter")
	em.Parent = holder
	em:SetDistanceAttenuation({ [8] = 1, [60] = 0.05 } :: any)
	wire(p, em)
	p:Play()
	if not looped then
		Debris:AddItem(if temp then part else holder, 20)
	end
	return holder
end

-- 서버가 SoundLoop 태그를 붙인 파트에 반복 3D 소리를 단다.
local function bindLoops()
	local handles: { [Instance]: Instance } = {}
	local function add(inst: Instance)
		if handles[inst] or not inst:IsA("BasePart") then
			return
		end
		local key = inst:GetAttribute("Sound")
		if typeof(key) == "string" then
			local h = Audio.playAt(key, inst, 0.7, true)
			if h then
				handles[inst] = h
			end
		end
	end
	CollectionService:GetInstanceAddedSignal("SoundLoop"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("SoundLoop"):Connect(function(inst)
		local h = handles[inst]
		if h then
			h:Destroy()
			handles[inst] = nil
		end
	end)
	for _, inst in CollectionService:GetTagged("SoundLoop") do
		add(inst)
	end
end

function Audio.start()
	pcall(function()
		SoundService.DefaultListenerLocation = Enum.ListenerLocation.Camera
	end)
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
	bindLoops()
	-- 조명 험: 방마다 첫 램프 하나에만 붙이고, 정전 중에는 음소거한다.
	task.spawn(function()
		workspace:WaitForChild("Shelter")
		local state = ReplicatedStorage:WaitForChild("ShelterState")
		task.wait(3)
		local humPlayers: { AudioPlayer } = {}
		for _, d in CollectionService:GetTagged("Lamp") do
			local model = d.Parent
			if d:IsA("BasePart") and model and model.Name:match("^%a+Lamp1$") and not model.Name:match("^Corridor") then
				local h = Audio.playAt("LampHum", d, 0.3, true)
				local p = h and h:FindFirstChildOfClass("AudioPlayer")
				if p then
					table.insert(humPlayers, p)
				end
			end
		end
		local function syncHum()
			local dark = state:GetAttribute("Blackout") == true
			for _, p in humPlayers do
				p.Volume = if dark then 0 else 0.3 * Settings.intensity * 1.4
			end
		end
		state:GetAttributeChangedSignal("Blackout"):Connect(syncHum)
		syncHum()
	end)
end

return Audio
