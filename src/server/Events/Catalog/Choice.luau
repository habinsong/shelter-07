--!strict
-- 선택: 두 길 중 하나를 함께 고른다. 과반이 이기고 동점이거나 시간이 지나면 둘째(조용한 쪽)로 간다.
local Ctx = require(script.Parent.Parent.Parent.Core.Context)
local State = require(script.Parent.Parent.Parent.Needs.State)
local ShelterNeeds = require(script.Parent.Parent.Parent.Needs.ShelterNeeds)
local PlayerNeeds = require(script.Parent.Parent.Parent.Needs.PlayerNeeds)
local Energy = require(script.Parent.Parent.Parent.Needs.Energy)
local Chairs = require(script.Parent.Parent.Parent.World.Chairs)
local Util = require(script.Parent.Parent.Util)

local WAIT = 18

type Option = { label: string, result: string, shared: { [string]: number }, calm: number, carbon: number?, burnChairs: boolean? }
-- when: 이 장면이 지금 상황과 맞는지. 없으면 언제나 나올 수 있다.
type Scene = { title: string, body: string, when: (() -> boolean)?, a: Option, b: Option }

-- 장면은 한쪽이 늘 이득인 틀을 피한다. 청정 쪽도 값을 치르고, 디젤 쪽도 때로는 합리적이다.
local SCENES: { Scene } = {
	{
		title = "남은 디젤 한 통",
		body = "전력이 바닥인데 기계실 구석에 디젤이 딱 한 통 남아 있어.",
		when = function()
			return ShelterNeeds.get("Power") < 45
		end,
		a = {
			label = "디젤 붓고 발전",
			result = "발전기가 힘차게 돌며 전력이 차올랐어. 대신 환기구로 매연이 번졌어.",
			shared = { Power = 30 },
			calm = -4,
			carbon = 8,
		},
		b = {
			label = "기름 없이 수동 발전",
			result = "기름 대신 손이 뻐근할 때까지 수동 발전기를 돌려 겨우 급한 불을 껐어.",
			shared = { Power = 10 },
			calm = -2,
		},
	},
	{
		title = "옆 대피소 무전",
		body = "근처 대피소에서 전력이 끊겼다며 비상 전원을 요청했어.",
		when = function()
			return ShelterNeeds.get("Power") >= 20
		end,
		a = {
			label = "전력 나눠 주기",
			result = "근처 대피소에서 전기가 들어왔다고 연락이 왔어, 우리 전기는 부족하지만..",
			shared = { Power = -15 },
			calm = 10,
		},
		b = {
			label = "여유 없다고 거절",
			result = "미안하다는 말이 끝나기도 전에 무전이 뚝 끊겼어.",
			shared = {},
			calm = -6,
		},
	},
	{
		title = "가시지 않는 열기",
		body = "대피소 안이 찜통이야. 냉방을 끝까지 올리면 식겠지만 전력이 빠듯해.",
		a = {
			label = "냉방 최대 가동",
			result = "금세 서늘한 바람이 돌았어. 대신 전력 눈금이 눈에 띄게 줄었어.",
			shared = { Power = -14 },
			calm = 8,
		},
		b = {
			label = "젖은 수건으로 버티기",
			result = "물을 적셔 목에 둘렀지만 후끈한 공기는 좀처럼 안 빠졌어.",
			shared = { Water = -5 },
			calm = -3,
		},
	},
	{
		title = "터빈 축 소음",
		body = "해치 위 터빈 축에서 쇠가 긁히는 거친 소리가 들려와.",
		when = function()
			return Energy.turbineBuilt() and not Energy.turbineBroken()
		end,
		a = {
			label = "세우고 기름칠",
			result = "잠깐 멈추고 기름을 쳤더니 거슬리던 소음이 싹 사라졌어.",
			shared = { Power = -6 },
			calm = 2,
		},
		b = {
			label = "계속 돌리기",
			result = "전력은 조금 더 뽑았지만 쇳소리가 방 안까지 울려 퍼졌어.",
			shared = { Power = 5 },
			calm = -4,
		},
	},
	{
		title = "패널 위 먼지",
		body = "지상 태양광 패널 위로 흙먼지가 두껍게 쌓여 있어.",
		when = function()
			return Energy.solarBuilt() > 0
		end,
		a = {
			label = "올라가 닦기",
			result = "물을 좀 썼지만 유리면이 말끔해지면서 발전량이 살아났어.",
			shared = { Power = 8, Water = -4 },
			calm = 0,
		},
		b = {
			label = "그냥 두기",
			result = "힘은 아꼈지만 먼지 때문에 태양광 출력이 조금 떨어졌어.",
			shared = { Power = -4 },
			calm = 3,
		},
	},
	{
		title = "해치 앞의 밤이",
		body = "긁는 소리가 나서 가 보니 밤이가 해치 앞에서 안절부절못하고 있어.",
		a = {
			label = "안아서 달래기",
			result = "품에 안고 등을 쓸어 주니 금세 골골거리며 잠들었어.",
			shared = {},
			calm = 12,
		},
		b = {
			label = "그냥 두기",
			result = "밤이가 한참 동안 해치 앞을 서성이며 낮게 울었어.",
			shared = {},
			calm = -4,
		},
	},
	{
		title = "도윤이의 장부",
		body = "서랍 안에서 도윤이의 디젤 장부를 찾았는데, 마지막 칸이 비어 있어.",
		a = {
			label = "오늘 기록 적기",
			result = "오늘 쓴 전력 기록을 차분히 적어 넣고 나니 마음이 정리됐어.",
			shared = {},
			calm = 6,
		},
		b = {
			label = "서랍 닫기",
			result = "괜히 찜찜해서 그대로 서랍을 밀어 넣고 돌아섰어.",
			shared = {},
			calm = -2,
		},
	},
	{
		title = "시든 화분",
		body = "실내가 너무 건조해서 화분 잎이 힘없이 축 처졌어.",
		when = function()
			return (State.get("PlantStage") or 0) >= 1
		end,
		a = {
			label = "물 주기",
			result = "식수를 조금 나눠 주자 천천히 잎사귀가 커졌어.",
			shared = { Water = -6 },
			calm = 8,
		},
		b = {
			label = "아껴 두기",
			result = "물은 아꼈지만 처진 잎을 볼 때마다 마음이 쓰이네.",
			shared = {},
			calm = -3,
		},
	},
	{
		title = "꺼져 가는 난로",
		body = "난로 땔감이 바닥났어. 낡은 나무 의자라도 쪼개 넣어야 할지 고민이야.",
		when = function()
			return not Chairs.burned() and ShelterNeeds.get("Warmth") < 60
		end,
		a = {
			label = "의자 쪼개 넣기",
			burnChairs = true,
			result = "불길이 살아나 방이 훈훈해졌어. 빈 의자 자리는 조금 허전해.",
			shared = { Warmth = 18 },
			calm = -5,
		},
		b = {
			label = "옷 껴입고 버티기",
			result = "두꺼운 옷을 껴입고 난로 곁에 바짝 앉아 버텼어.",
			shared = { Warmth = 6 },
			calm = 6,
		},
	},
}

local open: { scene: Scene, votes: { [Player]: number } }? = nil
local used: { [Scene]: boolean } = {} -- 이번 판에 이미 나온 장면

-- 상황에 맞고 아직 안 나온 장면을 고른다. 다 나왔으면 처음부터 다시 쓴다.
local function pickScene(): Scene
	local fit, fresh = {}, {}
	for _, s in SCENES do
		if not s.when or s.when() then
			table.insert(fit, s)
			if not used[s] then
				table.insert(fresh, s)
			end
		end
	end
	if #fresh == 0 then
		used = {}
		fresh = fit
	end
	local scene = fresh[math.random(#fresh)]
	used[scene] = true
	return scene
end

local function tally(votes: { [Player]: number }): number
	local a, b = 0, 0
	for _, v in votes do
		if v == 1 then
			a += 1
		else
			b += 1
		end
	end
	return if a > b then 1 else 2
end

Ctx.Remotes.get("ChoiceVote").OnServerEvent:Connect(function(p: Player, index: unknown)
	local cur = open
	if not cur or (index ~= 1 and index ~= 2) or not p:GetAttribute("InRun") or p:GetAttribute("Downed") then
		return
	end
	cur.votes[p] = index :: number
end)

return {
	name = "Choice",
	reset = function()
		used = {}
		Chairs.setBurned(false)
	end,
	run = function()
		local scene = pickScene()
		local cur = { scene = scene, votes = {} :: { [Player]: number } }
		open = cur
		-- 투표할 수 있는 사람에게만 보낸다(관전자와 기절한 사람은 제외).
		for _, p in Util.participants() do
			Ctx.Remotes.get("ChoiceOpen"):FireClient(p, {
				title = scene.title,
				body = scene.body,
				a = scene.a.label,
				b = scene.b.label,
				seconds = WAIT,
			})
		end
		local t = 0
		while t < WAIT and State.get("RunActive") do
			task.wait(0.25)
			t += 0.25
			local who = Util.participants()
			local done = #who > 0
			for _, p in who do
				if not cur.votes[p] then
					done = false
				end
			end
			if done then
				break
			end
		end
		open = nil
		if not State.get("RunActive") then
			return
		end
		local pick = if next(cur.votes) then tally(cur.votes) else 2
		local opt = if pick == 1 then scene.a else scene.b
		if opt.burnChairs then
			Chairs.setBurned(true)
		end
		for need, amount in opt.shared do
			ShelterNeeds.add(need, amount)
			if not State.get("RunActive") then
				return
			end
		end
		if opt.carbon then
			Energy.burnDiesel(opt.shared.Power or 0, opt.carbon)
		end
		for _, p in Util.participants() do
			PlayerNeeds.addCalm(p, opt.calm)
			if not State.get("RunActive") then
				return
			end
		end
		Ctx.Remotes.get("ChoiceClose"):FireAllClients(opt.result)
	end,
}
