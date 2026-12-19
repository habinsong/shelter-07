--!strict
-- 보폭이 커지면 양쪽 무릎 방향에 맞춰 주름과 두 줄 단을 함께 펼친다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local initial = setmetatable({}, { __mode = "k" }) :: { [MeshPart]: { size: Vector3, origin: CFrame } }

local function update(char: Model)
	local wear = char:FindFirstChild("SixtyWear")
	if not wear or not wear:FindFirstChild("Pleat_Drape_Pants") then
		return
	end
	local waist = char:FindFirstChild("LowerTorso")
	if not waist or not waist:IsA("BasePart") then
		return
	end
	local front, back, spread = 0, 0, 0
	for _, side in { "Left", "Right" } do
		local thigh = char:FindFirstChild(side .. "UpperLeg")
		local knee = thigh and thigh:FindFirstChild(side .. "KneeRigAttachment")
		local hip = thigh and thigh:FindFirstChild(side .. "HipRigAttachment")
		if not hip or not hip:IsA("Attachment") or not knee or not knee:IsA("Attachment") then
			return
		end
		local dir = waist.CFrame:VectorToObjectSpace((knee.WorldPosition - hip.WorldPosition).Unit)
		local angle = math.atan2(-dir.Z, math.max(0, -dir.Y))
		front = math.max(front, angle)
		back = math.max(back, -angle)
		spread = math.max(spread, math.abs(dir.X))
	end
	local pitch = (front - back) * 0.54
	local depth = 1 + math.clamp((front + back - 0.42) * 0.62, 0, 0.84)
	local width = 1 + math.clamp(spread - 0.19, 0, 0.42)
	for _, name in { "Pleat_Drape_Pants", "Pleat_Drape_Stitch" } do
		local part = wear:FindFirstChild(name)
		if not part or not part:IsA("MeshPart") then
			continue
		end
		local weld = part:FindFirstChildOfClass("Weld")
		if not weld then
			continue
		end
		local ref = initial[part]
		if not ref then
			ref = { size = part.Size, origin = weld.C0 }
			initial[part] = ref
		end
		local pivot = Vector3.new(0, ref.origin.Y + ref.size.Y / 2, ref.origin.Z)
		if name == "Pleat_Drape_Stitch" then
			local skirt = wear:FindFirstChild("Pleat_Drape_Pants")
			local base = if skirt and skirt:IsA("MeshPart") then initial[skirt] else nil
			if not base then
				continue
			end
			pivot = base.origin.Position + Vector3.yAxis * (base.size.Y / 2)
		end
		part.Size = ref.size * Vector3.new(width, 1, depth)
		weld.C0 = CFrame.new(pivot) * CFrame.Angles(pitch, 0, 0) * CFrame.new(-pivot) * ref.origin
	end
end
RunService.PreSimulation:Connect(function()
	for _, p in Players:GetPlayers() do
		if p.Character and p:GetAttribute("LookBottom") == 3 then
			update(p.Character)
		end
	end
end)
