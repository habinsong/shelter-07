--!strict
-- 밸런스 수치는 이 파일에서만 바꾼다.
return {
	DayLength = 60,
	-- 난이도: 은신처 수치 감소 배율과 하루 식량 소모 배율
	Difficulty = {
		Easy = { label = "쉬움", drain = 0.7, food = 0.75, aid = 20 },
		Normal = { label = "보통", drain = 1.0, food = 1.0, aid = 15 },
		Hard = { label = "어려움", drain = 1.35, food = 1.3, aid = 10 },
	},
	DawnEnd = 4,
	DuskStart = 40,
	NightStart = 44,
	FullDays = 15,
	ShortDays = 7,

	Start = { Air = 70, Water = 70, Power = 70, Warmth = 70, Food = 70 },
	-- 플레이어 1명당 초당 감소
	DrainPerPlayer = { Air = 0.30, Water = 0.26 },
	-- 인원과 무관한 초당 감소
	DrainFlat = { Power = 0.60, Warmth = 0.30 },
	FoodPerPlayerPerDay = 12,

	-- 혼자 하는 판은 밤이가 거들어 스테이션 효율이 오른다
	SoloBoost = 1.2,
	-- 스테이션 1회 회복량
	Station = {
		Air = { gain = 15, hold = 2, cooldown = 6 },
		Water = { gain = 15, hold = 2, cooldown = 6 },
		Power = { gain = 9, hold = 3, cooldown = 5, coopMult = 1.8, coopWindow = 3 },
		Warmth = { gain = 15, hold = 2, cooldown = 7 },
		Food = { gain = 18, hold = 3, cooldown = 10 },
	},

	Player = { Health = 100, Calm = 70, CalmDrainPerSec = 0.14, DarkCalmDrainPerSec = 0.35 },
	Shortage = {
		needs = { Air = true, Water = true, Warmth = true, Food = true },
		threshold = 20,
		-- 부족한 자원 개수별 초당 총 피해량. 자원마다 따로 부과하지 않는다.
		damagePerSec = { 0.10, 0.15, 0.18, 0.20 },
	},
	DownedReviveHealth = 30,

	-- 의식: 기본 평온 회복량, 동참 창(초)
	RitualJoinWindow = 8,
	RitualMult = { 1.0, 1.25, 1.5, 1.5 },
	Ritual = {
		Tea = { calm = 10, warmth = 4 },
		Meal = { calm = 16, food = -8 },
		Plant = { calm = 6 },
		Music = { calm = 9, others = 5 },
		Hammock = { calm = 8, health = 25 },
		Cat = { calm = 7 },
		Vr = { calm = 22 },
	},
	PlantStages = 5,

	-- 라디오 예보: 3초 길게 눌러 열고, 맞춘 점수가 1 이상이면 내일 이벤트 일부를 미리 본다
	Forecast = { hold = 3 },

	-- 에너지 전환. 숫자는 초안이며 플레이로 맞춘다(PRD 02-gameplay/energy-transition.md).
	Climate = {
		-- 디젤: 초당 전력이 오르고 탄소도 쌓인다. 전력이 가득 차면 스스로 꺼진다.
		Diesel = { power = 0.9, carbon = 0.4, calmDrain = 0.06, autoOff = 98 },
		-- 태양광은 낮에만, 풍력은 바람 세기에 따라. 둘 다 탄소 없음.
		Solar = { power = 0.55, units = 2, stormMult = 0.3 },
		Turbine = { power = 0.6 },
		-- 설비 하나를 세우는 데 드는 일손과 전력
		Build = { hold = 4, powerCost = 12 },
		-- 이벤트 강도 = 1 + pressure x 탄소/100. 탄소 40마다 위험 이벤트가 하루 1건 늘어난다(최대 2건)
		pressure = 1.0,
		extraEventPerCarbon = 40,
		-- 7일 판은 날이 적어 탄소가 더 빨리 쌓인다
		shortRunCarbonMult = 1.5,
		-- 전환 진행도 = 세운 설비 x buildPoints + 청정 전기 비율 x cleanPoints (최대 100)
		buildPoints = 20,
		cleanPoints = 40,
		transitionNeed = 80,
		-- 디젤을 쓰지 않은 날의 비율이 이만큼 되면 절전 엔딩 후보(7일 판 5일, 15일 판 11일)
		frugalShare = 0.7,
		-- 탄소가 이 수치 이상이면 바깥 공기가 오염돼 해치를 열 수 없는 봉쇄 엔딩
		lockedCarbon = 70,
	},

	Ar = { onSeconds = 10, rechargeSeconds = 3 },
	Vr = { seconds = 15 },

	-- 이벤트 시작 구간(하루 시간 중 초)
	EventWindow = { 8, 34 },
}
