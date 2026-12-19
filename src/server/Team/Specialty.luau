--!strict
-- 특기 1개: 효과는 작다(PRD 04-coop).
local Specialty = {}

Specialty.kinds = { Fix = true, Cook = true, Comms = true, Care = true }

function Specialty.set(p: Player, kind: string)
	if Specialty.kinds[kind] then
		p:SetAttribute("Specialty", kind)
	end
end

-- 특기가 맞으면 1 + pct, 아니면 1
function Specialty.bonus(p: Player, kind: string, pct: number): number
	return if p:GetAttribute("Specialty") == kind then 1 + pct else 1
end

return Specialty
