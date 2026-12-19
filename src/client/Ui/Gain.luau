--!strict
-- 수치가 오르면 목표 카드 아래에 "+15 공기" 알림이 떠올랐다 사라진다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Cartoon = require(script.Parent.Cartoon)
local Icons = require(script.Parent.Icons)
local Root = require(script.Parent.Root)
local Zones = require(script.Parent.Zones)
local C = Cartoon.color

local Gain = {}

type Kind = { key: string, name: string, color: Color3, shared: boolean }
local KINDS: { Kind } = {
	{ key = "Air", name = "공기", color = C.air, shared = true },
	{ key = "Water", name = "물", color = C.water, shared = true },
	{ key = "Power", name = "전력", color = C.power, shared = true },
	{ key = "Warmth", name = "온기", color = C.warmth, shared = true },
	{ key = "Food", name = "식량", color = C.food, shared = true },
	{ key = "Health", name = "체력", color = C.red, shared = false },
	{ key = "Calm", name = "평온", color = C.sky, shared = false },
}
local MIN_GAIN = 2
local MAX_GAIN = 45
local SLOT_H = 48
local TOP = 158
local LIFETIME = 1.6

function Gain.start()
	local player = Root.me()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Gain"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 5
	gui.Parent = Root.gui()
	Zones.fit(gui)
	local state = ReplicatedStorage:WaitForChild("ShelterState")

	local active = 0
	local function pop(kind: Kind, amount: number)
		local slot = active
		active += 1
		-- CanvasGroup에 상하좌우 4px 여유를 두어 pill 윤곽선이 잘리지 않게 한다.
		local group = Instance.new("CanvasGroup")
		group.BackgroundTransparency = 1
		group.AnchorPoint = Vector2.new(0.5, 0)
		group.Size = UDim2.fromOffset(164, 46)
		local y0 = TOP + slot * SLOT_H
		group.Position = UDim2.new(0.5, 0, 0, y0)
		group.Parent = gui

		local pill = Cartoon.box(group, UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), C.paper, 19, 2)
		Icons.draw(pill, kind.key, 26, kind.color).Position = UDim2.fromOffset(6, 6)
		local label = Cartoon.text(pill, string.format("+%d %s", math.round(amount), kind.name), 18, C.ink)
		label.Position = UDim2.fromOffset(38, 0)
		label.Size = UDim2.new(1, -46, 1, 0)
		label.TextXAlignment = Enum.TextXAlignment.Left

		TweenService:Create(group, TweenInfo.new(LIFETIME, Enum.EasingStyle.Quad), {
			Position = UDim2.new(0.5, 0, 0, y0 + 20),
			GroupTransparency = 1,
		}):Play()
		task.delay(LIFETIME, function()
			active -= 1
			group:Destroy()
		end)
	end

	local readyAt = 0
	local function watch(kind: Kind, source: Instance)
		local last = source:GetAttribute(kind.key)
		source:GetAttributeChangedSignal(kind.key):Connect(function()
			local now = source:GetAttribute(kind.key)
			local before = last
			last = now
			if typeof(now) ~= "number" or typeof(before) ~= "number" then
				return
			end
			local delta = now - before
			if
				state:GetAttribute("RunActive") == true
				and os.clock() > readyAt
				and delta >= MIN_GAIN
				and delta <= MAX_GAIN
			then
				pop(kind, delta)
			end
		end)
	end
	state:GetAttributeChangedSignal("RunActive"):Connect(function()
		readyAt = os.clock() + 2
	end)
	for _, kind in KINDS do
		watch(kind, if kind.shared then state else player)
	end
end

return Gain
