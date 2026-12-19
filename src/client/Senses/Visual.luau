--!strict
-- 시각 연출: 평온에 따른 색 변화, 진동 먼지, 탁자 대피 힌트.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Palette = require(ReplicatedStorage.Shared.Config.Palette)

local Visual = {}
local player = Players.LocalPlayer
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "SixtyTone"
cc.Parent = Lighting
local heatUntil, heatLen = 0, 1
local WARM = Color3.fromHex("E8B58A")

function Visual.start()
	RunService.RenderStepped:Connect(function()
		local calm: number = player:GetAttribute("Calm") or 70
		local k = 1 - math.clamp(calm / 100, 0, 1) -- 불안할수록 1
		cc.Saturation = -0.45 * k + 0.05
		cc.Contrast = 0.12 * k
		local tint = Color3.new(1, 1, 1):Lerp(Color3.fromHex("A9BCC9"), k * 0.6)
		-- 폭염: 끝나기 2초 전부터 서서히 걷힌다.
		local heat = math.clamp((heatUntil - os.clock()) / math.min(2, heatLen), 0, 1)
		cc.TintColor = tint:Lerp(WARM, heat * 0.55)
	end)
end

-- 폭염 동안 화면이 따뜻하게 물든다.
function Visual.heat(seconds: number)
	heatLen = seconds
	heatUntil = os.clock() + seconds
end

-- 천장에서 떨어지는 먼지
function Visual.dust(seconds: number)
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.Transparency = true, false, false, 1
	part.Size = Vector3.new(36, 0.5, 24)
	part.Position = Vector3.new(0, 13.5, 0)
	part.Parent = workspace
	local em = Instance.new("ParticleEmitter")
	em.Rate = 120
	em.Lifetime = NumberRange.new(1.2, 2)
	em.Speed = NumberRange.new(4, 8)
	em.EmissionDirection = Enum.NormalId.Bottom
	em.Size = NumberSequence.new(0.12)
	em.Transparency = NumberSequence.new(0.35)
	em.Color = ColorSequence.new(Palette.Vent)
	em.Parent = part
	task.delay(seconds, function()
		em.Enabled = false
		task.wait(2.2)
		part:Destroy()
	end)
end

-- 진동 전조: 안전한 탁자 둘레를 보여준다.
function Visual.tableHint(seconds: number)
	local tbl = workspace:FindFirstChild("Shelter") and workspace.Shelter:FindFirstChild("Table")
	if not tbl then
		return
	end
	local h = Instance.new("Highlight")
	h.FillTransparency = 1
	h.OutlineColor = Palette.Safe
	h.OutlineTransparency = 0.1
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Parent = tbl
	task.delay(seconds, function()
		h:Destroy()
	end)
end

return Visual
