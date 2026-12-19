--!strict
-- 공유 상태는 ReplicatedStorage.ShelterState 속성으로 복제한다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local existing = ReplicatedStorage:FindFirstChild("ShelterState")
local folder: Folder
if existing and existing:IsA("Folder") then
	folder = existing
else
	local created = Instance.new("Folder")
	created.Name = "ShelterState"
	created.Parent = ReplicatedStorage
	folder = created
end

local State = {}

function State.get(name: string): any
	return folder:GetAttribute(name)
end

function State.set(name: string, value: any)
	folder:SetAttribute(name, value)
end

function State.folder(): Folder
	return folder
end

return State
