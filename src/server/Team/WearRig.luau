--!strict
-- R15 패키지별 부품 중심 대신 실제 관절 사이를 기준으로 옷을 맞춘다.
local Wear = require(game:GetService("ReplicatedStorage").Shared.Util.Wear)
type Frame = Wear.Frame
local function point(part: BasePart, name: string): Vector3
	local a = part:FindFirstChild(name .. "RigAttachment")
	return if a and a:IsA("Attachment") then a.Position else Vector3.zero
end
local function body(char: Model, name: string): BasePart?
	local p = char:FindFirstChild(name)
	return if p and p:IsA("BasePart") then p else nil
end

return function(char: Model): { [string]: Frame }?
	local upper, lower, head = body(char, "UpperTorso"), body(char, "LowerTorso"), body(char, "Head")
	if not upper or not lower or not head then
		return nil
	end
	local waist = point(upper, "Waist")
	local height = (point(upper, "Neck") - waist).Y / 1.44
	local width = (point(upper, "RightShoulder") - point(upper, "LeftShoulder")).Magnitude / 1.226
	if height <= 0 or width <= 0 then
		return nil
	end
	local hips = (point(lower, "RightHip") + point(lower, "LeftHip")) * 0.5
	local hipWidth = (point(lower, "RightHip") - point(lower, "LeftHip")).Magnitude / 0.698
	local depth = (width + height) * 0.5
	local hipScale = Vector3.new(hipWidth, height, depth)
	local headScale = math.clamp(head.Size.Y / 1.18, 0.88 * height, 1.13 * height)
	local frames: { [string]: Frame } = {
		Head = {
			anchor = head,
			origin = CFrame.new(point(head, "Neck") + Vector3.yAxis * (0.415 * headScale)),
			scale = Vector3.one * headScale,
		},
		Chest = {
			anchor = upper,
			origin = CFrame.new(waist - Vector3.yAxis * (0.31 * height)),
			scale = Vector3.new(width, height, depth),
		},
		Hip = { anchor = lower, origin = CFrame.new(hips), scale = hipScale },
		Drape = { anchor = lower, origin = CFrame.new(hips), scale = hipScale },
	}
	for _, side in { "Left", "Right" } do
		local id = side:sub(1, 1)
		local function limb(
			key: string,
			partName: string,
			start: string,
			finish: string?,
			length: number,
			w: number
		): boolean
			local anchor = body(char, side .. partName)
			if not anchor then
				return false
			end
			local a = point(anchor, side .. start)
			local origin = CFrame.new(a)
			local y = height
			if finish then
				local axis = a - point(anchor, side .. finish)
				if axis.Magnitude < 0.01 then
					return false
				end
				y = axis.Magnitude / length
				local up = axis.Unit
				local right = up:Cross(Vector3.zAxis).Unit
				origin = CFrame.fromMatrix(a, right, up)
			end
			frames[id .. key] = { anchor = anchor, origin = origin, scale = Vector3.new(w, y, depth) }
			return true
		end
		if
			not limb("Arm", "UpperArm", "Shoulder", "Elbow", 0.7, width)
			or not limb("Fore", "LowerArm", "Elbow", "Wrist", 0.88, width)
			or not limb("Hand", "Hand", "Wrist", nil, 1, width)
			or not limb("Thigh", "UpperLeg", "Hip", "Knee", 1.19, hipWidth)
			or not limb("Shin", "LowerLeg", "Knee", "Ankle", 0.694, hipWidth)
			or not limb("Shoe", "Foot", "Ankle", nil, 1, hipWidth)
		then
			return nil
		end
	end
	return frames
end
