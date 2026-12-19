--!strict
-- 수치 아이콘: 도형 Frame만으로 그린다(이미지 에셋 없음). 색 원 위에 잉크색 심볼.
local Cartoon = require(script.Parent.Cartoon)
local C = Cartoon.color

local Icons = {}

local function shape(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	rot: number?,
	round: boolean?
): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = rot or 0
	f.Parent = parent
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
	end
	return f
end

local GLYPH: { [string]: (g: Frame, bg: Color3) -> () } = {
	Air = function(g)
		shape(g, 0.48, 0.33, 0.48, 0.1, C.ink, 0, true)
		shape(g, 0.52, 0.5, 0.56, 0.1, C.ink, 0, true)
		shape(g, 0.46, 0.67, 0.42, 0.1, C.ink, 0, true)
	end,
	Water = function(g)
		shape(g, 0.5, 0.62, 0.42, 0.42, C.ink, 0, true)
		shape(g, 0.5, 0.42, 0.28, 0.28, C.ink, 45, false)
	end,
	Power = function(g, bg)
		-- 건전지/배터리 형태
		shape(g, 0.46, 0.5, 0.52, 0.34, C.ink, 0, false)
		shape(g, 0.76, 0.5, 0.08, 0.16, C.ink, 0, false)
		shape(g, 0.42, 0.5, 0.34, 0.18, bg, 0, false)
	end,
	Warmth = function(g, bg)
		-- 온도계
		shape(g, 0.5, 0.4, 0.16, 0.48, C.ink, 0, true)
		shape(g, 0.5, 0.68, 0.3, 0.3, C.ink, 0, true)
		shape(g, 0.5, 0.5, 0.06, 0.28, bg, 0, true)
		shape(g, 0.5, 0.68, 0.14, 0.14, bg, 0, true)
	end,
	Food = function(g, bg)
		-- 통조림/식량 캔 형태 (얼굴처럼 보이지 않도록 명확한 캔 실루엣)
		shape(g, 0.5, 0.54, 0.44, 0.46, C.ink, 0, false)
		shape(g, 0.5, 0.31, 0.44, 0.12, C.ink, 0, true)
		shape(g, 0.5, 0.75, 0.44, 0.12, C.ink, 0, true)
		shape(g, 0.5, 0.31, 0.32, 0.06, bg, 0, true)
		shape(g, 0.5, 0.53, 0.32, 0.18, bg, 0, false)
		shape(g, 0.5, 0.53, 0.2, 0.07, C.ink, 0, true)
	end,
	Carbon = function(g)
		-- 연기/구름
		shape(g, 0.36, 0.56, 0.28, 0.28, C.ink, 0, true)
		shape(g, 0.54, 0.46, 0.36, 0.36, C.ink, 0, true)
		shape(g, 0.68, 0.6, 0.24, 0.24, C.ink, 0, true)
		shape(g, 0.5, 0.67, 0.54, 0.16, C.ink, 0, true)
	end,
	Health = function(g)
		-- 하트
		shape(g, 0.38, 0.43, 0.28, 0.28, C.ink, 0, true)
		shape(g, 0.62, 0.43, 0.28, 0.28, C.ink, 0, true)
		shape(g, 0.5, 0.56, 0.28, 0.28, C.ink, 45, false)
	end,
	Calm = function(g, bg)
		-- 초승달
		shape(g, 0.48, 0.5, 0.5, 0.5, C.ink, 0, true)
		shape(g, 0.63, 0.42, 0.42, 0.42, bg, 0, true)
	end,
}

-- 색 원(지름 d)과 그림을 그려 돌려준다.
function Icons.draw(parent: Instance, key: string, d: number, bg: Color3): Frame
	local circle = Cartoon.box(parent, UDim2.fromOffset(d, d), UDim2.fromOffset(0, 0), bg, d, 2)
	local draw = GLYPH[key]
	if draw then
		draw(circle, bg)
	end
	return circle
end

return Icons
