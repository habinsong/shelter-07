--!strict
-- 선택 순서는 기존 Player 속성과 호환된다.
local function hex(list: { string }): { Color3 }
	local out = {}
	for _, h in list do
		table.insert(out, Color3.fromHex(h))
	end
	return out
end

local Look = {
	skins = hex({ "F0BE98", "DFAB80", "CD9066", "B07950", "905334", "633D2C" }),
	shirts = hex({ "BF4937", "DC8332", "E9C464", "637B4A", "307276", "76628E", "EFE4CB", "38566F" }),
	pants = hex({ "344C68", "46515A", "9D734E", "69795D", "292932", "A44537" }),
	hairColors = hex({ "30232A", "613B2E", "A95932", "D6A458", "883534", "94979F" }),
	hairs = {
		{ name = "민머리", style = "Bald" },
		{ name = "숏컷", style = "Crop" },
		{ name = "긴 머리", style = "Cascade" },
		{ name = "포니테일", style = "Pony" },
		{ name = "올림머리", style = "Knot" },
		{ name = "볼캡", style = "Visor" },
	},
	tops = {
		{ name = "포켓 티", style = "Tee" },
		{ name = "헨리넥", style = "Henley" },
		{ name = "후드", style = "Hood" },
		{ name = "재킷", style = "Field" },
	},
	bottoms = {
		{ name = "긴바지", style = "Cargo" },
		{ name = "반바지", style = "Shorts", socks = "Bare" },
		{ name = "치마", style = "Pleat", socks = "Stocking" },
	},
	faces = { "미소", "차분", "졸림", "놀람", "윙크", "걱정" },
}
Look.fields = {
	LookSkin = #Look.skins,
	LookFace = #Look.faces,
	LookHair = #Look.hairs,
	LookHairColor = #Look.hairColors,
	LookTop = #Look.tops,
	LookShirt = #Look.shirts,
	LookBottom = #Look.bottoms,
	LookPants = #Look.pants,
}

function Look.read(owner: Instance?): { [string]: number }
	local values = {}
	for key, limit in Look.fields do
		local v = if owner then owner:GetAttribute(key) else nil
		values[key] = if typeof(v) == "number"
				and v % 1 == 0
				and v >= 1
				and v <= limit
			then v
			elseif key == "LookHair" or key == "LookTop" then 2
			else 1
	end
	return values
end
return Look
