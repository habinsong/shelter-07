--!strict
-- 게임 속 MR 홀로 테이블: 대피소 평면도와 실시간 3D 핀을 보여 준다.
-- 토큰을 누르면 전체 지도 -> 자원 설비 -> 긴급 경보 순으로 즉시 바뀐다.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local State = require(script.Parent.Parent.Needs.State)
local Build = require(script.Parent.Parent.World.Build)
local Models = require(script.Parent.Parent.World.Models)
local Layout = require(script.Parent.Parent.World.Layout)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local Type = require(ReplicatedStorage.Shared.Config.Typography)
local P = Ctx.Palette

local HoloTable = {}

type ModeInfo = { name: string, color: Color3 }
local MODES: { ModeInfo } = {
	{ name = "전체 지도", color = Color3.fromHex("5DBCE0") },
	{ name = "자원 설비", color = Color3.fromHex("64AD3B") },
	{ name = "긴급 경보", color = Color3.fromHex("D94836") },
}

type StationPin = { need: string, label: string, room: string, worldPos: Vector3 }
local STATIONS: { StationPin } = {
	{ need = "Air", label = "공기", room = "Machine", worldPos = Layout.at("Machine", -11.9, 0, -5).Position },
	{ need = "Power", label = "전력", room = "Machine", worldPos = Layout.at("Machine", -11.5, 0, 4).Position },
	{ need = "Water", label = "물", room = "Water", worldPos = Layout.at("Water", -10.2, 0, 0).Position },
	{ need = "Warmth", label = "온기", room = "Kitchen", worldPos = Layout.at("Kitchen", 8.6, 0, -6).Position },
	{ need = "Food", label = "식량", room = "Kitchen", worldPos = Layout.at("Kitchen", 8.4, 0, 4).Position },
}

local CENTER = Vector3.new(0, 3.75, -2)
local BASE = CENTER + Vector3.new(0, 0.42, 0) -- 홀로 발생기 윗면
local SCALE = 0.044
local SCREEN_W, SCREEN_H = 6.1, 4.1
local MAP_W, MAP_H = 610, 410
local MAP_CX, MAP_CY = MAP_W / 2, 225
local MAP_PX = 3.8 -- 스터드당 픽셀(월드 Z -45..45 -> 342px, 헤더 40px 아래로 여유 있게 배치)

local model: Model
local pins: Model
local tokenPart: BasePart? = nil
local tokenPrompt: ProximityPrompt? = nil
local modeLabel: TextLabel? = nil
local statusLabel: TextLabel? = nil
local headerBar: Frame? = nil
local roomBoxes: { [string]: { frame: Frame, stroke: UIStroke, sub: TextLabel } } = {}
local mode = 1

local function needColor(v: number): Color3
	if v < 30 then
		return Color3.fromHex("D94836")
	elseif v < 55 then
		return Color3.fromHex("EBB826")
	end
	return Color3.fromHex("64AD3B")
end

local function spawnPin(worldPos: Vector3, color: Color3)
	local px = math.clamp(worldPos.X * SCALE, -2.7, 2.7)
	local pz = math.clamp(worldPos.Z * SCALE, -1.75, 1.75)
	local pin = Models.spawn(pins, "HoloPin", CFrame.new(BASE + Vector3.new(px, 0, pz)))
	for _, d in pin:GetDescendants() do
		if d:IsA("BasePart") then
			d.Color = color
			d.Material = Enum.Material.Neon
		end
	end
end

local function buildScreen(parent: Model)
	-- Back 면(+Z)이 위(+Y)를 보도록 X축 -90도 회전하면 화면 위=-Z(북), 오른쪽=+X(동)가 된다.
	local screen = Build.part(
		parent,
		"HoloScreen",
		Vector3.new(SCREEN_W, SCREEN_H, 0.04),
		CFrame.new(CENTER + Vector3.new(0, 0.39, 0)) * CFrame.Angles(math.rad(-90), 0, 0),
		Color3.fromHex("0F1922"),
		Enum.Material.SmoothPlastic,
		{ Transparency = 0.15, CanCollide = false }
	)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "HoloMap"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(MAP_W, MAP_H)
	gui.LightInfluence = 0
	gui.Parent = screen

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromHex("0D161E")
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, 0, 0, 40)
	bar.BackgroundColor3 = MODES[1].color
	bar.BorderSizePixel = 0
	bar.Parent = bg
	headerBar = bar

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(18, 0)
	title.Size = UDim2.new(0.55, 0, 1, 0)
	title.FontFace = Type.stencil
	title.TextSize = 24
	title.TextColor3 = Color3.fromHex("10171D")
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "모드 1/3  전체 지도"
	title.Parent = bar
	modeLabel = title

	local stat = Instance.new("TextLabel")
	stat.BackgroundTransparency = 1
	stat.Position = UDim2.new(0.45, 0, 0, 0)
	stat.Size = UDim2.new(0.55, -18, 1, 0)
	stat.FontFace = Type.body
	stat.TextSize = 18
	stat.TextColor3 = Color3.fromHex("10171D")
	stat.TextXAlignment = Enum.TextXAlignment.Right
	stat.Text = ""
	stat.Parent = bar
	statusLabel = stat

	-- 대피소 7개 방 평면도
	roomBoxes = {}
	for _, key in Layout.order do
		local r = Layout.rooms[key]
		local rw = math.floor(r.hx * 2 * MAP_PX)
		local rh = math.floor(r.hz * 2 * MAP_PX)
		local rx = math.floor(MAP_CX + r.center.X * MAP_PX - rw / 2)
		local ry = math.floor(MAP_CY + r.center.Z * MAP_PX - rh / 2)

		local f = Instance.new("Frame")
		f.Position = UDim2.fromOffset(rx, ry)
		f.Size = UDim2.fromOffset(rw, rh)
		f.BackgroundColor3 = Color3.fromHex("182633")
		f.BorderSizePixel = 0
		f.Parent = bg
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = f
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromHex("3A566E")
		stroke.Thickness = 2
		stroke.Parent = f

		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.fromOffset(0, 6)
		name.Size = UDim2.new(1, 0, 0, 22)
		name.FontFace = Type.stencil
		name.TextSize = 17
		name.TextColor3 = Color3.fromHex("E6F0F5")
		name.Text = r.label
		name.Parent = f

		local sub = Instance.new("TextLabel")
		sub.BackgroundTransparency = 1
		sub.Position = UDim2.fromOffset(4, 28)
		sub.Size = UDim2.new(1, -8, 1, -32)
		sub.FontFace = Type.body
		sub.TextSize = 14
		sub.TextWrapped = true
		sub.TextColor3 = Color3.fromHex("9DB6C9")
		sub.Text = ""
		sub.Parent = f

		roomBoxes[key] = { frame = f, stroke = stroke, sub = sub }
	end
end

local function roomOf(pos: Vector3): string?
	for _, key in Layout.order do
		local r = Layout.rooms[key]
		local d = pos - r.center
		if math.abs(d.X) <= r.hx + 2 and math.abs(d.Z) <= r.hz + 2 then
			return key
		end
	end
	return nil
end

function HoloTable.build(parent: Model)
	model = Build.model(parent, "HoloTable")
	pins = Build.model(model, "Pins")
	Models.spawn(model, "HoloEmitter", CFrame.new(CENTER))
	buildScreen(model)

	local token =
		Models.mesh(Models.spawn(model, "HoloToken", CFrame.new(CENTER + Vector3.new(3.9, 0, 1.6))), "HoloToken")
	token.Material = Enum.Material.Neon
	token.Color = MODES[mode].color
	tokenPart = token

	tokenPrompt = StationBase.attach(token, {
		action = "지도 전환",
		object = "홀로그램: " .. MODES[mode].name,
		hold = 0.25,
		onTrigger = function()
			mode = mode % #MODES + 1
			HoloTable.update()
			Cues.all("ArScan", token.Position)
		end,
	})
	HoloTable.update()
end

function HoloTable.update()
	if not model then
		return
	end
	local info = MODES[mode]
	if tokenPart then
		tokenPart.Color = info.color
	end
	if tokenPrompt then
		tokenPrompt.ObjectText = "홀로그램: " .. info.name
	end
	if headerBar then
		headerBar.BackgroundColor3 = info.color
	end
	if modeLabel then
		modeLabel.Text = ("모드 %d/%d  %s"):format(mode, #MODES, info.name)
	end

	-- 현재 활성 경보(ArTag 중 Need 외, 또는 위험 상태) 수집
	local alertRooms: { [string]: string } = {}
	local alertCount = 0
	local alertPins: { Vector3 } = {}
	for _, inst in CollectionService:GetTagged("ArTag") do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) then
			local kind = inst:GetAttribute("ArKind")
			if kind ~= "Need" then
				alertCount += 1
				table.insert(alertPins, inst.Position)
				local rk = roomOf(inst.Position)
				if rk then
					alertRooms[rk] = if kind == "Flood"
						then "침수"
						elseif kind == "Storm" then "강풍"
						elseif kind == "Forecast" then "라디오"
						else "경보"
				end
			end
		end
	end
	if State.get("Heat") == true then
		alertCount += 1
		alertRooms.Water = "폭염 대피"
	end
	local breach = State.get("Breach")
	if breach == "West" then
		alertCount += 1
		alertRooms.Machine = "공기 누출"
	elseif breach == "East" then
		alertCount += 1
		alertRooms.Kitchen = "열기 누출"
	end
	if State.get("Blackout") == true then
		alertCount += 1
		alertRooms.Machine = "정전 복구"
	end

	-- 5대 자원 수치 조회
	local roomNeeds: { [string]: { string } } = {}
	local roomMinNeed: { [string]: number } = {}
	local worstName, worstVal = "공기", 101
	for _, st in STATIONS do
		local v = math.floor((State.get(st.need) or 0) + 0.5)
		if v < worstVal then
			worstName, worstVal = st.label, v
		end
		roomNeeds[st.room] = roomNeeds[st.room] or {}
		table.insert(roomNeeds[st.room], ("%s %d"):format(st.label, v))
		roomMinNeed[st.room] = math.min(roomMinNeed[st.room] or 101, v)
	end

	-- 방별 평면도 갱신
	for key, box in roomBoxes do
		local alert = alertRooms[key]
		local minV = roomMinNeed[key]
		local lines = roomNeeds[key]
		if mode == 1 then
			-- 전체 지도: 경보 빨강, 부족 노랑, 정상 하늘
			local col = if alert then P.Warn elseif minV and minV < 55 then needColor(minV) else info.color
			box.stroke.Color = col
			box.frame.BackgroundColor3 = if alert then Color3.fromHex("3A1C1B") else Color3.fromHex("182633")
			box.sub.TextColor3 = if alert then Color3.fromHex("FF9B8E") else Color3.fromHex("B9D0E0")
			box.sub.Text = alert or (if lines then table.concat(lines, " ") else "안정")
		elseif mode == 2 then
			-- 자원 설비: 설비 있는 방만 수치 색상 강조
			if lines and minV then
				local col = needColor(minV)
				box.stroke.Color = col
				box.frame.BackgroundColor3 = if minV < 30 then Color3.fromHex("3A1C1B") else Color3.fromHex("1A2A24")
				box.sub.TextColor3 = col
				box.sub.Text = table.concat(lines, "\n")
			else
				box.stroke.Color = Color3.fromHex("283642")
				box.frame.BackgroundColor3 = Color3.fromHex("111A22")
				box.sub.TextColor3 = Color3.fromHex("536575")
				box.sub.Text = "-"
			end
		else
			-- 긴급 경보: 경보 또는 위험(<45) 설비만 빨갛게 강조
			local lowWarn = minV ~= nil and minV < 45
			if alert or lowWarn then
				box.stroke.Color = P.Warn
				box.frame.BackgroundColor3 = Color3.fromHex("441B19")
				box.sub.TextColor3 = Color3.fromHex("FFB3A7")
				box.sub.Text = alert or ("위험 " .. (if lines then table.concat(lines, " ") else ""))
			else
				box.stroke.Color = Color3.fromHex("26313B")
				box.frame.BackgroundColor3 = Color3.fromHex("10171E")
				box.sub.TextColor3 = Color3.fromHex("4E5F6E")
				box.sub.Text = "이상 없음"
			end
		end
	end

	if statusLabel then
		if mode == 1 then
			statusLabel.Text = ("경보 %d건  최저 %s %d"):format(alertCount, worstName, worstVal)
		elseif mode == 2 then
			statusLabel.Text = ("최저 자원 %s %d"):format(worstName, worstVal)
		else
			statusLabel.Text = if alertCount > 0 then ("경보 %d건 발생"):format(alertCount) else "현재 경보 없음"
		end
	end

	-- 3D 홀로그램 핀 갱신
	pins:ClearAllChildren()
	if mode == 1 or mode == 2 then
		for _, st in STATIONS do
			local v = State.get(st.need) or 0
			local col = if mode == 2 then needColor(v) else (if v < 45 then P.Warn else info.color)
			spawnPin(st.worldPos, col)
		end
	end
	if mode == 1 or mode == 3 then
		for _, pos in alertPins do
			spawnPin(pos, P.Warn)
		end
		if mode == 3 then
			for _, st in STATIONS do
				if (State.get(st.need) or 100) < 45 then
					spawnPin(st.worldPos, P.Warn)
				end
			end
		end
	end
end

return HoloTable
