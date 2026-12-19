--!strict
-- 파트 생성 헬퍼. 모든 월드 오브젝트는 이것으로 만든다.
local Build = {}

export type Opts = { Transparency: number?, CanCollide: boolean?, Shape: Enum.PartType?, Tag: string? }

function Build.part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	opts: Opts?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if opts then
		p.Transparency = opts.Transparency or 0
		if opts.CanCollide ~= nil then
			p.CanCollide = opts.CanCollide
		end
		if opts.Shape then
			p.Shape = opts.Shape
		end
	end
	p.Parent = parent
	return p
end

-- 축이 로컬 Z인 원판(벽 부착용). cf의 +Z가 방 안쪽.
function Build.disc(
	parent: Instance,
	name: string,
	diameter: number,
	thickness: number,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	return Build.part(
		parent,
		name,
		Vector3.new(thickness, diameter, diameter),
		cf * CFrame.Angles(0, math.rad(90), 0),
		color,
		material,
		{ Shape = Enum.PartType.Cylinder }
	)
end

-- 세로 원기둥(축이 Y).
function Build.cylinder(
	parent: Instance,
	name: string,
	diameter: number,
	height: number,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	return Build.part(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		cf * CFrame.Angles(0, 0, math.rad(90)),
		color,
		material,
		{ Shape = Enum.PartType.Cylinder }
	)
end

function Build.model(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- 벽에 쓰는 스텐실 글자(SurfaceGui). 직각, 글로우 없음.
function Build.stencil(part: Part, text: string, face: Enum.NormalId, color: Color3, textScale: number?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.2
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.FontFace = require(game:GetService("ReplicatedStorage").Shared.Config.Typography).stencil
	label.Parent = gui
	if textScale then
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = math.floor(50 * textScale)
		c.Parent = label
	end
	return label
end

return Build
