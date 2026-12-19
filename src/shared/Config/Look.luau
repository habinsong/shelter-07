--!strict
-- 캐릭터 외형 선택지. 색은 인덱스로 주고받고 서버가 범위를 검사한다.
local function hex(list: { string }): { Color3 }
	local out = {}
	for _, h in list do
		table.insert(out, Color3.fromHex(h))
	end
	return out
end

return {
	skins = hex({ "EDC3A0", "E0AB82", "CC9266", "AC744E", "8A5634", "64381F" }),
	shirts = hex({ "E5513D", "F28A3C", "F5C842", "7CC24A", "3C8DDE", "9B72CF", "EEF3F5", "2F3F78" }),
	pants = hex({ "2F3F78", "39444B", "6B4F3A", "4F5E57", "1B2024", "7B8791" }),
	hairColors = hex({ "2D1E14", "5B3A24", "A8663A", "D9A441", "C8402E", "9AA6AE" }),
	shoe = Color3.fromHex("22262A"),
	-- 머리: Blender 모델 Wear의 부품 이름. 없음은 빈 목록이다.
	hairs = {
		{ name = "민머리", parts = {} },
		{ name = "짧은 머리", parts = { "HairShort_Hair" } },
		{ name = "긴 머리", parts = { "HairLong_Hair" } },
		{ name = "말총머리", parts = { "HairPony_Hair" } },
		{ name = "올림머리", parts = { "HairBun_Hair" } },
		{ name = "모자", parts = { "Cap_Crown", "Cap_Brim" } },
	},
	-- 상의: sleeves는 소매 길이(short면 아래팔이 맨살), parts는 겉옷 부품
	tops = {
		{ name = "티셔츠", sleeves = "short", parts = {} },
		{ name = "긴팔", sleeves = "long", parts = {} },
		{ name = "후드", sleeves = "long", parts = { "Hoodie_Hood", "Hoodie_Pocket", "Hoodie_Cord" } },
		{ name = "재킷", sleeves = "long", parts = { "Jacket_Cloth", "Jacket_Zip" } },
	},
	-- 하의: legs는 다리 덮음(long/short/none)
	bottoms = {
		{ name = "긴바지", legs = "long", parts = {} },
		{ name = "반바지", legs = "short", parts = {} },
		{ name = "치마", legs = "none", parts = { "Skirt_Cloth", "Skirt_Hem" } },
	},
	-- 얼굴: 눈 모양, 입 모양
	faces = {
		{ name = "웃음", eyes = "dot", mouth = "smile" },
		{ name = "무표정", eyes = "dot", mouth = "flat" },
		{ name = "졸림", eyes = "line", mouth = "flat" },
		{ name = "놀람", eyes = "big", mouth = "ring" },
		{ name = "윙크", eyes = "wink", mouth = "smile" },
		{ name = "걱정", eyes = "dot", mouth = "frown" },
	},
}
