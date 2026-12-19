--!strict
-- 장치 프롬프트를 쓸 수 없는 사람에게는 보이지 않게 한다: 관전자, 기절한 사람, VR을 쓴 사람.
-- 서버도 같은 조건으로 거절하므로, 여기서 끄지 않으면 눌러도 아무 일이 없는 프롬프트가 남는다.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PromptGate = {}

function PromptGate.start()
	local me = Players.LocalPlayer
	local state = ReplicatedStorage:WaitForChild("ShelterState")
	local function sync()
		ProximityPromptService.Enabled = state:GetAttribute("RunActive") ~= true
			or (
				me:GetAttribute("InRun") == true
				and me:GetAttribute("Downed") ~= true
				and me:GetAttribute("InVr") ~= true
				and me:GetAttribute("ReadingJournal") ~= true
			)
	end
	state:GetAttributeChangedSignal("RunActive"):Connect(sync)
	for _, name in { "InRun", "Downed", "InVr", "ReadingJournal" } do
		me:GetAttributeChangedSignal(name):Connect(sync)
	end
	sync()

	-- 서버의 Enabled는 시간대와 공유 식량을 따른다. 개인별 사용 여부는 이 화면의 거리만 바꾼다.
	for _, key in { "Ritual_Tea", "Ritual_Meal", "Ritual_Music" } do
		local function bind(prompt: Instance)
			if not prompt:IsA("ProximityPrompt") then
				return
			end
			local range = prompt.MaxActivationDistance
			local function update()
				local used = me:GetAttribute(key)
				prompt.MaxActivationDistance = if used and used == state:GetAttribute("Day") then 0 else range
			end
			local done = me:GetAttributeChangedSignal(key):Connect(update)
			local day = state:GetAttributeChangedSignal("Day"):Connect(update)
			prompt.Destroying:Once(function()
				done:Disconnect()
				day:Disconnect()
			end)
			update()
		end
		CollectionService:GetInstanceAddedSignal(key):Connect(bind)
		for _, prompt in CollectionService:GetTagged(key) do
			bind(prompt)
		end
	end
end

return PromptGate
