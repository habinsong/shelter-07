--!strict
-- Blender FBX는 색과 재질을 싣지 않는다. MeshPart 이름별로 팔레트 색과 재질을 입힌다.
local Ctx = require(script.Parent.Parent.Core.Context)
local P = Ctx.Palette
local M = Enum.Material

export type Style = { color: Color3, material: Enum.Material, transparency: number? }

local function s(color: Color3 | string, material: Enum.Material, transparency: number?): Style
	local c: Color3 = if typeof(color) == "string" then Color3.fromHex(color) else color
	return { color = c, material = material, transparency = transparency }
end

local FUR = "3B3B40"
local STEEL = "56626B" -- 큰 금속면은 조명에 하얗게 날아가지 않게 Vent보다 어둡게
local LEAF = "5F8F3E"
local TRUNK = "5A4332"

local STYLES: { [string]: Style } = {
	-- 껍데기
	Shell_WallN = s(P.Concrete, M.Concrete),
	Shell_WallS = s(P.Concrete, M.Concrete),
	Shell_WallE = s(P.Concrete, M.Concrete),
	Shell_WallW = s(P.Concrete, M.Concrete),
	Shell_Trim = s(STEEL, M.Metal),
	Shell_Floor = s(P.ConcreteDark, M.Concrete),
	Shell_FloorBoltsA = s(P.Vent, M.Metal),
	Shell_FloorBoltsB = s(P.Vent, M.Metal),
	Shell_FloorLine = s("A9C02E", M.SmoothPlastic),
	Shell_Drains = s(P.Rubber, M.Metal),
	Shell_Ceiling = s(P.ConcreteDark, M.Concrete),
	Shell_CeilingVents = s(STEEL, M.Metal),
	Shell_Conduit = s(STEEL, M.Metal),
	Shell_Vent = s(STEEL, M.Metal),
	Shell_VentHub = s(P.Rubber, M.Metal),
	Beam_IBeam = s(STEEL, M.Metal),
	Beam_Bolts = s(P.Rubber, M.Metal),
	Beam_Stiffeners = s(STEEL, M.Metal),
	Lamp_Diffuser = s(P.Fluorescent, M.Neon),
	Lamp_Housing = s(STEEL, M.Metal),
	Lamp_Louvers = s(P.Rubber, M.Metal),
	-- 벽 부착물
	Clock_Case = s(P.Rubber, M.Metal),
	Clock_Face = s(P.Fluorescent, M.SmoothPlastic),
	Clock_Hand = s(P.Warn, M.SmoothPlastic),
	Clock_Hours = s(P.Rubber, M.SmoothPlastic),
	Clock_Mins = s(P.Rubber, M.SmoothPlastic),
	Clock_Hub = s(P.Vent, M.Metal),
	Clock_Bolts = s(P.Vent, M.Metal),
	Gauge_Plate = s(P.Rubber, M.Metal),
	Gauge_Face = s(P.Fluorescent, M.SmoothPlastic),
	Gauge_Needle = s(P.Warn, M.SmoothPlastic),
	Gauge_Hub = s(P.Vent, M.Metal),
	Gauge_Bolts = s(P.Vent, M.Metal),
	Gauge_Ticks = s(P.Rubber, M.SmoothPlastic),
	Gauge_TicksLow = s(P.Warn, M.SmoothPlastic),
	Sign_Plate = s(P.Rubber, M.Metal),
	Sign_Rivets = s(P.Vent, M.Metal),
	Spec_Plate = s(P.Rubber, M.Metal),
	Spec_Bolts = s(P.Vent, M.Metal),
	Switch_Plate = s(P.Rubber, M.Metal),
	Switch_Bolts = s(P.Vent, M.Metal),
	StoryBoard_Frame = s(P.Vent, M.Metal),
	StoryBoard_Rail = s(P.Rubber, M.Metal),
	StoryBoard_Slate = s(P.ConcreteDark, M.Concrete),
	ArBoard_Body = s("5B6B63", M.SmoothPlastic),
	ArBoard_Holes = s(P.Rubber, M.SmoothPlastic),
	ArBoard_Hooks = s(P.Vent, M.Metal),
	Hatch_Door = s(P.Vent, M.DiamondPlate),
	Hatch_Frame = s(P.ConcreteDark, M.Metal),
	Hatch_Hinges = s(P.Rubber, M.Metal),
	Hatch_Hub = s(P.Safe, M.Metal),
	Hatch_Ribs = s(P.Rubber, M.Metal),
	Hatch_Wheel = s(STEEL, M.Metal),
	-- 스테이션
	Filter_Body = s(P.Fabric, M.Metal),
	Filter_Fan = s(P.Rubber, M.Metal),
	Filter_Grille = s(P.ConcreteDark, M.Metal),
	Filter_Lever = s(P.Safe, M.Metal),
	Filter_Ring = s(P.Rubber, M.Metal),
	Pump_Tank = s(P.Fabric, M.Metal),
	Pump_Bands = s(P.Rubber, M.Metal),
	Pump_Fittings = s(P.Vent, M.Metal),
	Pump_Gauge = s(P.Fluorescent, M.SmoothPlastic),
	Pump_Handle = s(P.Safe, M.Metal),
	Pump_Pipe = s(STEEL, M.Metal),
	Pump_Post = s(P.Rubber, M.Metal),
	Pump_Saddle = s(P.Rubber, M.Metal),
	Diesel_Skid = s(P.Rubber, M.Metal),
	Diesel_Engine = s(STEEL, M.Metal),
	Diesel_Alternator = s(P.Fabric, M.Metal),
	Diesel_Radiator = s(P.Rubber, M.Metal),
	Diesel_Tank = s(P.Warn, M.Metal),
	Diesel_Exhaust = s(P.Vent, M.Metal),
	Diesel_Panel = s(P.Rubber, M.Metal),
	Diesel_Dials = s(P.Fluorescent, M.SmoothPlastic),
	Diesel_Switch = s(P.Safe, M.Metal),
	Diesel_Bolts = s(P.Vent, M.Metal),
	Solar_Frame = s(P.Vent, M.Metal),
	Solar_Plate = s(P.Rubber, M.SmoothPlastic),
	Solar_Cells = s("23406E", M.SmoothPlastic),
	Solar_Stand = s(STEEL, M.Metal),
	Solar_Box = s(P.Rubber, M.Metal),
	Turbine_Base = s(P.Rubber, M.Metal),
	Turbine_Tower = s("C9D1D6", M.SmoothPlastic),
	Turbine_Nacelle = s("C9D1D6", M.SmoothPlastic),
	Turbine_Rotor = s("DDE4E8", M.SmoothPlastic),
	Gen_Base = s(P.Rubber, M.Metal),
	Gen_Bracket = s(P.Vent, M.Metal),
	Gen_Flywheel = s(STEEL, M.Metal),
	Gen_Motor = s(P.Fabric, M.Metal),
	Stove_Body = s(P.Rubber, M.Metal),
	Stove_DoorFrame = s("404246", M.Metal),
	Stove_Fire = s(P.Warn, M.Neon),
	Stove_Flue = s("313338", M.Metal),
	Stove_Handle = s("AB7846", M.Metal),
	Stove_Top = s("26282C", M.Metal),
	KitchenCounter_Body = s(P.Wood, M.Wood),
	KitchenCounter_Handles = s(P.Vent, M.Metal),
	KitchenCounter_Top = s("8A6A4C", M.Wood),
	CookPot_Body = s(STEEL, M.Metal),
	CookPot_Handles = s(P.Rubber, M.Metal),
	CookPot_Lid = s(P.Vent, M.Metal),
	CookPot_LidDisc = s(P.Rubber, M.Metal),
	RadioShelf_Body = s(P.Wood, M.Wood),
	RadioShelf_Handles = s(P.Vent, M.Metal),
	RadioShelf_Top = s("8A6A4C", M.Wood),
	Radio_RadioBody = s(P.Wood, M.Wood),
	Radio_RadioCloth = s("2F3A35", M.SmoothPlastic),
	Radio_RadioPanel = s(P.Rubber, M.SmoothPlastic),
	Radio_RadioTrim = s(P.Vent, M.Metal),
	Radio_Rubber = s(P.Rubber, M.SmoothPlastic),
	Radio_LampGreen = s(P.Safe, M.Neon),
	Radio_NeedleRed = s(P.Warn, M.SmoothPlastic),
	-- 힐링
	TeaCounter_Body = s(P.Wood, M.Wood),
	TeaCounter_Handles = s(P.Vent, M.Metal),
	TeaCounter_Top = s("8A6A4C", M.Wood),
	TeaSet_Ceramic = s("D8D2C4", M.SmoothPlastic),
	TeaSet_KettleDark = s(P.Rubber, M.Metal),
	TeaSet_KettleSteel = s(P.Vent, M.Metal),
	TeaSet_Tea = s("7A4A2A", M.SmoothPlastic),
	MusicShelf = s(P.Wood, M.Wood),
	MusicBox_Brass = s("B58B3A", M.Metal),
	MusicBox_Felt = s("7A2E2A", M.SmoothPlastic),
	MusicBox_Wood = s("7A5A40", M.Wood),
	MusicBox_WoodDark = s("4A3526", M.Wood),
	Hammock_Cloth = s("D9A25B", M.SmoothPlastic),
	Hammock_Hooks = s(P.Vent, M.Metal),
	Hammock_Posts = s(P.Wood, M.Wood),
	Hammock_Ropes = s("8A7A62", M.SmoothPlastic),
	Plant_Pot = s("A8603F", M.Slate),
	Plant_Soil = s("3A2A20", M.Ground),
	Plant1_Stem = s("4F6B2E", M.Grass),
	Plant2_Stem = s("4F6B2E", M.Grass),
	Plant3_Stem = s("4F6B2E", M.Grass),
	Plant1_Leaves = s(LEAF, M.Grass),
	Plant2_Leaves = s(LEAF, M.Grass),
	Plant3_Leaves = s(LEAF, M.Grass),
	Plant3_Buds = s("D98A9B", M.SmoothPlastic),
	Cat_Body = s(FUR, M.SmoothPlastic),
	Cat_Ears = s(FUR, M.SmoothPlastic),
	Cat_Tail = s(FUR, M.SmoothPlastic),
	Cat_Eyes = s("E8C24A", M.SmoothPlastic),
	Cat_Nose = s("C48A8A", M.SmoothPlastic),
	Table_Frame = s(P.Rubber, M.Metal),
	Table_Top = s(P.Wood, M.Wood),
	-- 공동 식탁과 해먹 위 인화 사진. 지도와 사진은 GLB에 포함된 인쇄 색을 유지한다.
	Lamp_Red = s("A23B2B", M.Metal),
	Lamp_Iron = s("30353A", M.Metal),
	Lamp_Tin = s("9DA6A4", M.Metal),
	Lamp_Glass = s("EBD9AC", M.SmoothPlastic),
	Lamp_Brass = s("D09A4E", M.Metal),
	Pot_Leather = s("72432E", M.Wood),
	Pot_Iron = s("30353A", M.Metal),
	Pot_Enamel = s("285857", M.SmoothPlastic),
	Pot_Ivory = s("F4E7C4", M.SmoothPlastic),
	Pot_Tin = s("9DA6A4", M.Metal),
	Soup_Stew = s("AB4926", M.SmoothPlastic),
	Soup_Carrot = s("FC892E", M.SmoothPlastic),
	Soup_Potato = s("EDD188", M.SmoothPlastic),
	Soup_Meat = s("773529", M.SmoothPlastic),
	Soup_Pea = s("6D963C", M.SmoothPlastic),
	Opener_Iron = s("30353A", M.Metal),
	Opener_Red = s("96392C", M.SmoothPlastic),
	Opener_Tin = s("9DA6A4", M.Metal),
	Map_Print = s("FFFFFF", M.SmoothPlastic),
	Compass_Brass = s("D09A4E", M.Metal),
	Compass_Ivory = s("F4E7C4", M.SmoothPlastic),
	Compass_Iron = s("30353A", M.Metal),
	Compass_Ink = s("454240", M.SmoothPlastic),
	Compass_Red = s("96392C", M.Metal),
	Log_Leather = s("72432E", M.Leather),
	Log_Paper = s("E5D5AF", M.SmoothPlastic),
	Log_Ivory = s("F4E7C4", M.SmoothPlastic),
	Log_Tape = s("CEAC72", M.SmoothPlastic),
	Log_Red = s("96392C", M.Fabric),
	Pencil_Brass = s("D09A4E", M.SmoothPlastic),
	Pencil_Tin = s("9DA6A4", M.Metal),
	Pencil_Red = s("96392C", M.SmoothPlastic),
	Pencil_Paper = s("E5D5AF", M.Wood),
	Pencil_Ink = s("454240", M.SmoothPlastic),
	Photo_White = s("F2EDE3", M.SmoothPlastic),
	Photo_Print = s("FFFFFF", M.SmoothPlastic),
	Photo_Tape = s("CEAC72", M.SmoothPlastic),
	-- XR
	HoloEmitter_Base = s(P.Rubber, M.Metal),
	HoloEmitter_Edge = s(P.Vent, M.Metal),
	HoloEmitter_Lens = s("4FB6C9", M.Neon, 0.35),
	HoloToken = s(P.Warn, M.Metal),
	HoloPin_Cone = s(P.Safe, M.Neon),
	HoloPin_Ring = s(P.Safe, M.Neon),
	Bowl_Ceramic = s("D8D2C4", M.SmoothPlastic),
	Bowl_Soup = s("8A5A2B", M.SmoothPlastic),
	VrChair_Base = s(P.Rubber, M.Metal),
	VrChair_Cushion = s("3E6F96", M.SmoothPlastic),
	VrChair_Frame = s(P.Vent, M.Metal),
	ArBoard_Hook = s(P.Vent, M.Metal),
	Desk_Top = s("8A6A4C", M.Wood),
	Desk_Frame = s(STEEL, M.Metal),
	Desk_Drawers = s(P.Wood, M.Wood),
	Desk_Fronts = s("7A5C41", M.Wood),
	Desk_Handles = s(P.Vent, M.Metal),
	Desk_Tower = s(P.Rubber, M.Metal),
	Desk_TowerPanel = s(STEEL, M.Metal),
	Desk_PowerLed = s(P.Safe, M.Neon),
	Desk_MonitorStand = s(STEEL, M.Metal),
	Desk_Monitor = s(P.Rubber, M.SmoothPlastic),
	Desk_Screen = s("16242C", M.SmoothPlastic),
	Desk_Keyboard = s(P.Rubber, M.SmoothPlastic),
	Desk_Keys = s("39444B", M.SmoothPlastic),
	Desk_Pad = s("2F3A35", M.SmoothPlastic),
	Desk_Mouse = s(P.Rubber, M.SmoothPlastic),
	Desk_Lamp = s(STEEL, M.Metal),
	Desk_LampHead = s(P.Rubber, M.Metal),
	Desk_LampBulb = s(P.Fluorescent, M.Neon),
	CommsDesk_Top = s("8A6A4C", M.Wood),
	CommsDesk_Frame = s(STEEL, M.Metal),
	CommsDesk_Drawers = s(P.Wood, M.Wood),
	CommsDesk_Fronts = s(STEEL, M.Metal),
	CommsDesk_Handles = s(P.Vent, M.Metal),
	CommsDesk_MicStand = s(P.Rubber, M.Metal),
	CommsDesk_MicHead = s(P.Vent, M.Metal),
	CommsDesk_PhonesBand = s(P.Rubber, M.SmoothPlastic),
	CommsDesk_PhonesCups = s(P.Fabric, M.SmoothPlastic),
	CommsDesk_KeyBase = s(P.Rubber, M.SmoothPlastic),
	CommsDesk_KeyLever = s(P.Vent, M.Metal),
	CommsDesk_Recorder = s(STEEL, M.Metal),
	CommsDesk_Reels = s(P.Vent, M.Metal),
	CommsDesk_Knobs = s(P.Rubber, M.SmoothPlastic),
	CommsDesk_Paper = s(P.Fluorescent, M.SmoothPlastic),
	CommsDesk_Pencil = s(P.Warn, M.SmoothPlastic),
	CommsDesk_Panel = s(STEEL, M.Metal),
	CommsDesk_Dials = s(P.Rubber, M.SmoothPlastic),
	CommsDesk_Leds = s(P.Safe, M.Neon),
	Lockers_Body = s(STEEL, M.Metal),
	Lockers_Plinth = s(P.ConcreteDark, M.Metal),
	Lockers_Cap = s(P.ConcreteDark, M.Metal),
	Lockers_Doors = s("4B6A5E", M.Metal),
	Lockers_Vents = s(P.Rubber, M.Metal),
	Lockers_Handles = s(P.Vent, M.Metal),
	Lockers_Labels = s(P.Fluorescent, M.SmoothPlastic),
	Lockers_Stripe = s(P.Warn, M.SmoothPlastic),
	PipeRack_Plate = s(P.ConcreteDark, M.Metal),
	PipeRack_Pipes = s(STEEL, M.Metal),
	PipeRack_PipesBlue = s("3E6E8C", M.Metal),
	PipeRack_Brackets = s(P.Rubber, M.Metal),
	PipeRack_Flanges = s(P.Vent, M.Metal),
	PipeRack_Wheels = s(P.Warn, M.Metal),
	PipeRack_GaugeRim = s(P.Vent, M.Metal),
	PipeRack_GaugeFace = s(P.Fluorescent, M.SmoothPlastic),
	PipeRack_GaugeNeedle = s(P.Warn, M.SmoothPlastic),
	Bulkhead_Plate = s(STEEL, M.Metal),
	Bulkhead_Stripe = s(P.Warn, M.SmoothPlastic),
	Bulkhead_Seam = s(P.Rubber, M.SmoothPlastic),
	Bulkhead_Bolts = s(P.Vent, M.Metal),
	Bulkhead_Wheel = s(P.Warn, M.Metal),
	Bulkhead_Box = s(P.Rubber, M.Metal),
	Bulkhead_Lever = s(P.Warn, M.Metal),
	Bulkhead_Light = s(P.Safe, M.Neon),
	-- 숲
	Pine_Trunk = s(TRUNK, M.Wood),
	Pine_Foliage = s("2F5A3A", M.Grass),
	Broad_Trunk = s(TRUNK, M.Wood),
	Broad_Crown = s("4E8A3C", M.Grass),
	Birch_Trunk = s("D9D6CC", M.Wood),
	Birch_Crown = s("86A83C", M.Grass),
	Birch_Marks = s(P.Rubber, M.SmoothPlastic),
	Rock_A = s("6C7075", M.Slate),
	Rock_B = s("6C7075", M.Slate),
	Rock_C = s("6C7075", M.Slate),
	Log = s(TRUNK, M.Wood),
	Grass_Tuft = s("6E9A3A", M.Grass),
	Fern = s("3F7A3A", M.Grass),
	Sea_Shore = s("B9B08E", M.Sand),
	Sea_Water = s("3E6F86", M.Glass, 0.25),
	Night_Terrain = s("3A4A56", M.Slate),
	Night_Moon = s("C9D1D6", M.SmoothPlastic),
	Night_Stars = s(P.Fluorescent, M.Neon),
	Forest_Terrain = s("4F7A3A", M.Grass),
}

for i = 1, 6 do
	local prefix = "Tin" .. i .. "_"
	STYLES[prefix .. "Tin"] = s("9DA6A4", M.Metal)
	STYLES[prefix .. "Iron"] = s("30353A", M.Metal)
	STYLES[prefix .. "Ivory"] = s("F4E7C4", M.SmoothPlastic)
	STYLES[prefix .. "Red"] = s("96392C", M.SmoothPlastic)
	STYLES[prefix .. "Olive"] = s("768047", M.SmoothPlastic)
	STYLES[prefix .. "Blue"] = s("3D6484", M.SmoothPlastic)
end

-- 접두사 규칙: 헤드셋·고글은 부품 이름이 같은 형식이다.
local SUFFIX: { [string]: Style } = {
	-- 방 구조 모델(Hub, RoomEnd, RoomCorner, Corridor)
	_Wall = s(P.Concrete, M.Concrete),
	_Trim = s(STEEL, M.Metal),
	_Stripe = s(P.Vent, M.SmoothPlastic),
	_Floor = s(P.ConcreteDark, M.Concrete),
	_Bolts = s(P.Vent, M.Metal),
	_Ceiling = s(P.ConcreteDark, M.Concrete),
	_Conduit = s(STEEL, M.Metal),
	_Vent = s(P.Rubber, M.Metal),
	_GlossBlack = s("15181A", M.SmoothPlastic),
	_Foam = s(P.Rubber, M.SmoothPlastic),
	_HeadsetMetal = s(P.Vent, M.Metal),
	_HeadsetShell = s("D9DEE1", M.SmoothPlastic),
	_LensGlass = s("1A2830", M.Glass, 0.3),
	_SafeGlow = s(P.Safe, M.Neon), --ui-lint-ok Blender 메시 이름이며 UI가 아니다
	_StrapFabric = s("2B3033", M.SmoothPlastic),
}

local FALLBACK = s(P.Vent, M.Metal)

-- 해치실은 GLB 노드 이름의 마지막 필드가 자재다.
local BAY: { [string]: Style } = {
	Concrete = s("536069", M.Concrete), Iron = s("30414A", M.Metal),
	Steel = s("71838B", M.Metal), Zinc = s("B4C4C9", M.Metal),
	Black = s("19262D", M.Metal), Blue = s("163767", M.SmoothPlastic),
	Indigo = s("234B78", M.SmoothPlastic), Copper = s("B47348", M.Metal),
	Safety = s("E4AB45", M.SmoothPlastic), Seal = s("0E171F", M.SmoothPlastic),
	Red = s("A03828", M.SmoothPlastic), Glass = s("A1D1DF", M.Glass, 0.54),
	Daylight = s("ECF7FF", M.Neon), Green = s("92BFB1", M.Metal),
	Light = s("FFEDCB", M.Neon), Teal = s("346365", M.Metal),
	Deck = s("41525B", M.DiamondPlate), Datum = s("52636A", M.DiamondPlate),
	Rotor = s("D1DAD9", M.SmoothPlastic), Nacelle = s("395159", M.Metal),
	Tower = s("66818A", M.Metal), Base = s("3B4B54", M.Metal),
	Stand = s("819198", M.Metal), Bus = s("85A0B1", M.Metal),
}

local ModelStyle = {}

function ModelStyle.applyBay(part: BasePart)
	local key = part.Name:match("_(%w+)$")
	local style = assert(key and BAY[key], part.Name)
	part.Material = style.material
	part.Color = style.color
	part.Transparency = style.transparency or 0
end

function ModelStyle.lookup(name: string): Style
	local exact = STYLES[name]
	if exact then
		return exact
	end
	for suffix, style in SUFFIX do
		if string.sub(name, -#suffix) == suffix then
			return style
		end
	end
	return FALLBACK
end

function ModelStyle.apply(part: BasePart)
	local st = ModelStyle.lookup(part.Name)
	part.Color = st.color
	part.Material = st.material
	part.Transparency = st.transparency or 0
end

return ModelStyle
