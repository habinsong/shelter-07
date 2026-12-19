--!strict
-- 이벤트 공통 도우미.
local Players = game:GetService("Players")

local Util = {}

function Util.root(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- 중앙 탁자 아래 구역 안인지
function Util.underTable(p: Player): boolean
	local r = Util.root(p)
	local zone = workspace:FindFirstChild("Shelter") and workspace.Shelter:FindFirstChild("TableZone") :: BasePart?
	if not r or not zone then
		return false
	end
	local rel = zone.CFrame:PointToObjectSpace(r.Position)
	local s = zone.Size / 2
	return math.abs(rel.X) <= s.X + 1 and math.abs(rel.Z) <= s.Z + 1.2 and rel.Y <= s.Y + 2
end

function Util.participants(): { Player }
	local list = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("InRun") and not p:GetAttribute("Downed") then
			table.insert(list, p)
		end
	end
	return list
end

return Util
