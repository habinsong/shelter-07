--!strict
-- 서버가 ShelterState.Party(JSON)로 내려 주는 파티 상태를 읽는다.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Member = { id: number, name: string, ready: boolean, host: boolean, spec: string? }
export type Party = {
	mode: string,
	max: number,
	difficulty: string,
	days: number,
	canStart: boolean,
	members: { Member },
}

local PartyState = {}

function PartyState.get(): Party?
	local state = ReplicatedStorage:WaitForChild("ShelterState")
	local raw = state:GetAttribute("Party")
	if typeof(raw) ~= "string" then
		return nil
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok then decoded else nil
end

function PartyState.onChange(fn: () -> ())
	ReplicatedStorage:WaitForChild("ShelterState"):GetAttributeChangedSignal("Party"):Connect(fn)
end

return PartyState
