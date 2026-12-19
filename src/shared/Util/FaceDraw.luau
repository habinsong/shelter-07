--!strict
-- 얼굴을 Frame 도형으로 그린다. 서버(머리 SurfaceGui)와 클라이언트(옷장 미리보기)가 같이 쓴다.
local Look = require(script.Parent.Parent.Config.Look)

local FaceDraw = {}

local INK = Color3.fromHex("1B2024")

local function frame(parent: Instance, ax: number, ay: number, w: number, h: number, round: boolean): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(ax, ay)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = INK
	f.BorderSizePixel = 0
	f.Parent = parent
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
	end
	return f
end

local function eye(parent: Instance, kind: string, x: number)
	if kind == "dot" then
		frame(parent, x, 0.42, 0.1, 0.1, true)
	elseif kind == "big" then
		frame(parent, x, 0.42, 0.14, 0.14, true)
	elseif kind == "line" or kind == "wink" then
		frame(parent, x, 0.43, 0.15, 0.04, true)
	end
end

-- 호 모양 입: 클립 틀 안에서 스트로크가 잘리지 않도록 안쪽으로 여백을 두고 절반만 드러낸다.
local function arc(parent: Instance, smile: boolean, stroke: number)
	local clip = frame(parent, 0.5, if smile then 0.69 else 0.72, 0.34, 0.15, false)
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1
	ring.BorderSizePixel = 0
	ring.Size = UDim2.new(1, -stroke * 2, 2, -stroke * 2)
	ring.Position = UDim2.new(0, stroke, if smile then -1 else 0, stroke)
	ring.Parent = clip
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = ring
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = stroke
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = ring
end

-- parent: 정사각 영역(이 안에서 비율로 그린다). stroke: 입 선 굵기(픽셀).
function FaceDraw.build(parent: GuiObject, faceIndex: number, stroke: number)
	local spec = Look.faces[faceIndex] or Look.faces[1]
	local holder = Instance.new("Frame")
	holder.Name = "Face"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = parent
	if spec.eyes == "wink" then
		eye(holder, "dot", 0.35)
		eye(holder, "wink", 0.65)
	else
		eye(holder, spec.eyes, 0.35)
		eye(holder, spec.eyes, 0.65)
	end
	if spec.mouth == "smile" then
		arc(holder, true, stroke)
	elseif spec.mouth == "frown" then
		arc(holder, false, stroke)
	elseif spec.mouth == "flat" then
		frame(holder, 0.5, 0.7, 0.2, 0.04, true)
	elseif spec.mouth == "ring" then
		local r = frame(holder, 0.5, 0.72, 0.11, 0.11, true)
		r.BackgroundTransparency = 1
		local s = Instance.new("UIStroke")
		s.Color = INK
		s.Thickness = stroke
		s.Parent = r
	end
	return holder
end

return FaceDraw
