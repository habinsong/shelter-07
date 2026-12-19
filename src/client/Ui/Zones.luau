--!strict
-- 화면 구역과 반응형 스케일(스마트폰 세로/가로, 태블릿, PC).
-- 왼쪽 상태(NeedsHud), 화면 중앙(TimeHud/Objective/Banner/Choice/Tuner), 오른쪽 말풍선(Speech).
local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")

local Zones = {}

Zones.LEFT_W = 228
Zones.LEFT = 12 + Zones.LEFT_W + 16 -- 256
Zones.SPEECH_W = 332
Zones.SPEECH_MARGIN = 12
Zones.RIGHT = Zones.SPEECH_W + Zones.SPEECH_MARGIN + 16 -- 360
Zones.CENTER_DX = 0
Zones.CENTER_W = 396
-- 중앙 폭 396이 좌·우 구역 중 넓은 쪽(RIGHT=360)과 겹치지 않는 최소 폭
Zones.DESIGN_W = math.max(Zones.LEFT, Zones.RIGHT) * 2 + Zones.CENTER_W -- 1116
Zones.COMPACT_W = 620
local DESIGN_H = 540
local COMPACT_DESIGN_W = Zones.LEFT + Zones.RIGHT -- 시간 표시 아래에 상태 카드와 말풍선을 나란히 둔다.

function Zones.viewport(): Vector2
	local cam = Workspace.CurrentCamera
	return if cam and cam.ViewportSize.X > 0 and cam.ViewportSize.Y > 0
		then cam.ViewportSize
		else Vector2.new(1280, 720)
end

function Zones.topInset(): number
	local ok, tl = pcall(function()
		return GuiService:GetGuiInset()
	end)
	return if ok and typeof(tl) == "Vector2" then tl.Y else 0
end

function Zones.isCompact(): boolean
	return Zones.viewport().X < Zones.COMPACT_W
end

function Zones.onResize(fn: (vp: Vector2) -> ())
	local camConn: RBXScriptConnection? = nil
	local function bind()
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		local cam = Workspace.CurrentCamera
		if cam then
			camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				fn(Zones.viewport())
			end)
		end
		fn(Zones.viewport())
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bind)
	bind()
end

local function hudFactor(vp: Vector2): number
	local availH = math.max(220, vp.Y - Zones.topInset())
	if vp.X < Zones.COMPACT_W then
		return math.clamp(math.min((vp.X - 16) / COMPACT_DESIGN_W, availH / DESIGN_H), 0.54, 1)
	end
	return math.clamp(math.min(vp.X / Zones.DESIGN_W, availH / DESIGN_H), 0.45, 1)
end

-- 화면 가운데 배치. y는 위쪽 기준(px) 또는 scaleY 기준.
function Zones.center(width: number, y: number, scaleY: number?): UDim2
	return UDim2.new(0.5, -width / 2, scaleY or 0, y)
end

-- 상단 HUD ScreenGui에 붙여 폭과 높이에 맞춰 축소한다.
function Zones.fit(target: Instance)
	local scale = Instance.new("UIScale")
	scale.Name = "Fit"
	scale.Parent = target
	Zones.onResize(function(vp)
		scale.Scale = hudFactor(vp)
	end)
end

-- 왼쪽 상태 카드는 Roblox 버튼 아래에 둔다. 시간과 말풍선은 빈 상단 공간을 쓴다.
function Zones.fitTop(gui: ScreenGui, align: "center" | "right")
	local scale = Instance.new("UIScale")
	scale.Name = "Fit"
	scale.Parent = gui
	local function layout(vp: Vector2)
		local factor = hudFactor(vp)
		scale.Scale = factor
		local bar = GuiService.TopbarInset
		local width = (if align == "center" then Zones.CENTER_W else Zones.SPEECH_W) * factor
		local left = if align == "center" then (vp.X - width) / 2 else vp.X - Zones.SPEECH_MARGIN * factor - width
		local fits = vp.X >= Zones.COMPACT_W
			and left >= bar.Min.X + 6
			and (bar.Width <= 0 or left + width <= bar.Max.X)
		gui.ScreenInsets = if fits then Enum.ScreenInsets.DeviceSafeInsets else Enum.ScreenInsets.CoreUISafeInsets
	end
	Zones.onResize(layout)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(function()
		layout(Zones.viewport())
	end)
end

-- 단일 카드/패널(boxW x boxH)이 화면 폭과 높이를 절대 넘치지 않도록 UIScale을 맞춘다.
-- 반환되는 갱신 함수를 부르면 동적 크기 변화(탭 전환, 인원 변경 등)도 즉시 반영한다.
function Zones.fitBox(
	target: Instance,
	boxW: number,
	boxH: number,
	padX: number?,
	padY: number?,
	useTopInset: boolean?,
	maxHeightFrac: number?
): (number, number) -> number
	local scale = Instance.new("UIScale")
	scale.Name = "Fit"
	scale.Parent = target
	local curW, curH = boxW, boxH
	local px, py = padX or 24, padY or 24
	local function apply(vp: Vector2): number
		local top = if useTopInset then Zones.topInset() else 0
		local availW = math.max(220, vp.X - px)
		local availH = math.max(180, (vp.Y - top - py) * (maxHeightFrac or 1))
		local s = math.clamp(math.min(availW / math.max(1, curW), availH / math.max(1, curH)), 0.35, 1)
		scale.Scale = s
		return s
	end
	Zones.onResize(function(vp)
		apply(vp)
	end)
	return function(w: number, h: number): number
		curW, curH = w, h
		return apply(Zones.viewport())
	end
end

return Zones
