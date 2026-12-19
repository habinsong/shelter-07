--!strict
-- 위치 있는 반복 소리 표시. 클라이언트 Audio가 태그를 보고 3D 소리를 붙인다.
local CollectionService = game:GetService("CollectionService")

local SoundLoops = {}

function SoundLoops.add(part: Instance, key: string)
	part:SetAttribute("Sound", key)
	CollectionService:AddTag(part, "SoundLoop")
end

function SoundLoops.remove(part: Instance)
	CollectionService:RemoveTag(part, "SoundLoop")
end

return SoundLoops
