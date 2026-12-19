--!strict
-- 거주실 남벽 상황판: 대피소 평면도와 실시간 3D 핀, 전기원 가동 상태와 탄소를 보여 준다.
-- 토큰을 누르면 전체 지도 -> 자원 설비 -> 긴급 경보 순으로 즉시 바뀐다.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Ctx = require(script.Parent.Parent.Core.Context)
local Cues = require(script.Parent.Parent.Core.Cues)
local Energy = require(script.Parent.Parent.Needs.Energy)
local State = require(script.Parent.Parent.Needs.State)
local Build = require(script.Parent.Parent.World.Build)
local Models = require(script.Parent.Parent.World.Models)
local Layout = require(script.Parent.Parent.World.Layout)
local StationBase = require(script.Parent.Parent.Stations.StationBase)
local Plan = require(script.Parent.HoloPlan)
local Bulkhead = require(script.Parent.Parent.World.Bulkhead)

local HoloTable = {}

local MODES = { "전체 지도", "자원 설비", "긴급 경보" }
local COLORS = { Plan.live, Color3.fromHex("79D3F2"), Plan.red }
local STATIONS = {
	{ need = "Air", label = "공기", room = "Machine", model = "AirFilter" },
	{ need = "Power", label = "전력", room = "Machine", model = "Generator" },
	{ need = "Water", label = "물", room = "Water", model = "WaterPump" },
	{ need = "Warmth", label = "온기", room = "Kitchen", model = "Stove" },
	{ need = "Food", label = "식량", room = "Kitchen", model = "Kitchen" },
}

-- 원본 받침의 +Y는 방 안(-Z), +X는 벽을 보는 사람의 오른쪽(-X)을 향한다.
local MOUNT = Layout.at("Hub", -9.35, 5.3, Layout.rooms.Hub.hz - 0.04)
	* CFrame.Angles(0, math.pi, 0)
	* CFrame.Angles(math.pi / 2, 0, 0)
local SCREEN = MOUNT * CFrame.new(0, 0.39, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
local SCREEN_W, SCREEN_H = 6.1, 4.1
local mode = 1
local token: MeshPart
local pins: Model
local locations: { [string]: Vector2 } = {}
local markers: { [Instance | string]: Model } = {}

local function level(v: number): Color3?
	return if v < 30 then Plan.red elseif v < 55 then Plan.low else nil
end

-- 화면과 입체 핀이 동일한 도면 좌표를 공유한다.
local function pin(key: Instance | string, point: Vector2, color: Color3)
	local cf = MOUNT
		* CFrame.new((point.X / Plan.width - 0.5) * SCREEN_W, 0.42, (point.Y / Plan.height - 0.5) * SCREEN_H)
	local marker = markers[key]
	if not marker then
		marker = Models.spawn(pins, "HoloPin", cf)
		marker:ScaleTo(0.22)
		markers[key] = marker
	end
	marker:PivotTo(cf)
	for _, part in marker:GetDescendants() do
		if part:IsA("BasePart") then
			part.Color = color
			part.Material = Enum.Material.Neon
			part.CanQuery = false
		end
	end
end

function HoloTable.build(parent: Model)
	mode = 1
	local model = Build.model(parent, "HoloTable")
	pins = Build.model(model, "Pins")
	markers = {}
	Models.spawn(model, "HoloEmitter", MOUNT)
	local screen = Build.part(
		model,
		"HoloScreen",
		Vector3.new(SCREEN_W, SCREEN_H, 0.04),
		SCREEN,
		Color3.fromHex("101E26"),
		Enum.Material.SmoothPlastic,
		{ CanCollide = false, Transparency = 0.15 }
	)
	Plan.build(screen, MODES)
	screen:AddTag("HoloScreen")
	for _, st in STATIONS do
		local source = parent:FindFirstChild(st.model)
		if source and source:IsA("Model") then
			local point = Plan.point(source:GetPivot().Position)
			if point then
				locations[st.need] = point
			end
		end
	end
	token = Models.mesh(Models.spawn(model, "HoloToken", MOUNT * CFrame.new(4, 0, 1.2)), "HoloToken")
	token.Material = Enum.Material.Neon
	local function selectMode(index: number)
		if mode == index then
			return
		end
		mode = index
		HoloTable.update()
		Cues.all("ArScan", token.Position)
	end
	for i in MODES do
		local tab = Build.part(
			model,
			"Mode" .. i,
			Vector3.new(SCREEN_W / #MODES, 0.48, 0.05),
			SCREEN * CFrame.new((i - 2) * SCREEN_W / #MODES, SCREEN_H / 2 - 0.24, 0.05),
			COLORS[i],
			nil,
			{ Transparency = 1, CanCollide = false }
		)
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 9
		click.Parent = tab
		click.MouseClick:Connect(function(player)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if
				not root
				or not root:IsA("BasePart")
				or (root.Position - tab.Position).Magnitude > click.MaxActivationDistance
			then
				return
			end
			if
				State.get("RunActive")
				and player:GetAttribute("InRun")
				and not player:GetAttribute("Downed")
				and not player:GetAttribute("InVr")
			then
				selectMode(i)
			end
		end)
	end
	local prompt = StationBase.attach(token, {
		action = "지도 전환",
		hold = 0.25,
		onTrigger = function()
			selectMode(mode % #MODES + 1)
		end,
	})
	-- 같은 벽의 오르골과 동시에 조작할 수 있어야 한다.
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.UIOffset = Vector2.new(58, -38)
	HoloTable.update()
end

local function plantText(): string
	local lines = {}
	if Energy.solarBuilt() > 0 then
		table.insert(lines, ("태양광 %d/%d"):format(Energy.solarBuilt(), Ctx.Balance.Climate.Solar.units))
	end
	if Energy.turbineBuilt() then
		table.insert(lines, if Energy.turbineBroken() then "터빈 고장" else "터빈 가동")
	end
	return table.concat(lines, "\n")
end

local function add(lines: { [string]: { string } }, room: string, value: string)
	lines[room] = lines[room] or {}
	table.insert(lines[room], value)
end

function HoloTable.update()
	if not pins then
		return
	end
	if State.get("Phase") == "Lobby" then
		mode = 1
	end
	token.Color = COLORS[mode]
	local active: { [Instance | string]: boolean } = {}
	local function mark(key: Instance | string, point: Vector2, color: Color3)
		active[key] = true
		pin(key, point, color)
	end

	local alerts: { [string]: { string } } = {}
	local count = 0
	local function alert(room: string, message: string)
		add(alerts, room, message)
		count += 1
	end
	for _, inst in CollectionService:GetTagged("ArTag") do
		if not inst:IsA("BasePart") or not inst:IsDescendantOf(workspace) then
			continue
		end
		local kind = inst:GetAttribute("ArKind")
		if kind ~= "Breach" and kind ~= "Storm" and kind ~= "Flood" then
			continue
		end
		local point, room = Plan.point(inst.Position)
		if room and point then
			alert(
				room,
				if kind == "Flood"
					then "침수"
					elseif kind == "Storm" then "강풍"
					elseif room == "Machine" then "공기 누출"
					else "열기 누출"
			)
			if mode ~= 2 then
				mark(inst, point, Plan.red)
			end
		end
	end
	if State.get("Heat") then
		alert("Water", "폭염 대피")
	end
	if State.get("Blackout") then
		alert("Machine", "정전 복구")
	end
	if Energy.turbineBroken() then
		alert("Hatch", "터빈 고장")
	end

	local needs: { [string]: { string } } = {}
	local minimum: { [string]: number } = {}
	local worst, value, atRisk = "", 101, 0
	for _, st in STATIONS do
		local v = State.get(st.need) or Ctx.Balance.Start[st.need]
		if v < value then
			worst, value = st.label, v
		end
		if v < 45 then
			atRisk += 1
		end
		if mode ~= 3 or v < 45 then
			add(needs, st.room, ("%s %d"):format(st.label, math.round(v)))
			minimum[st.room] = math.min(minimum[st.room] or 101, v)
			local point = locations[st.need]
			if point then
				mark(st.need, point, if mode == 3 then Plan.red else level(v) or COLORS[2])
			end
		end
	end
	if mode == 2 and Energy.diesel() then
		add(needs, "Machine", "디젤 가동")
	end
	local warning = if count == 0 then "경보 없음" else ("경보 %d건"):format(count)
	if mode == 2 then
		Plan.header(
			mode,
			COLORS[mode],
			("탄소 %d"):format(math.round(Energy.carbon())),
			("청정 전력 %d%%"):format(State.get("CleanShare") or 0),
			false,
			nil
		)
	elseif mode == 3 then
		Plan.header(
			mode,
			COLORS[mode],
			warning,
			("위험 설비 %d곳"):format(atRisk),
			count > 0,
			if atRisk > 0 then Plan.red else nil
		)
	else
		Plan.header(
			mode,
			COLORS[mode],
			warning,
			("최저 %s %d"):format(worst, math.round(value)),
			count > 0,
			level(value)
		)
	end
	for _, key in Layout.order do
		local lines = needs[key]
		local low = minimum[key]
		local detail, accent = "", nil :: Color3?
		if mode ~= 2 and alerts[key] then
			detail, accent = table.concat(alerts[key], "\n"), Plan.red
		elseif lines and low then
			detail = table.concat(lines, if mode == 1 then "  " else "\n")
			accent = if mode == 3 then Plan.red else level(low) or (if mode == 2 then COLORS[2] else nil)
		elseif mode == 2 and key == "Hatch" then
			detail = plantText()
			if detail ~= "" then
				accent = if Energy.turbineBroken() then Plan.red else Plan.live
			end
		elseif key == "Comms" and State.get("ForecastOpen") and mode == 1 then
			detail, accent = "라디오", Plan.live
		elseif key == "Hub" and mode == 1 then
			accent = Plan.live
		end
		Plan.room(key, detail, accent, mode ~= 1 and detail == "")
	end
	for _, side in { "West", "East", "Hatch", "Vr" } do
		Plan.gate(side, Bulkhead.isSealed(side))
	end

	if mode == 1 then
		for _, p in Players:GetPlayers() do
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if p:GetAttribute("InRun") and root and root:IsA("BasePart") then
				local point = Plan.point(root.Position)
				if point then
					mark(p, point, Plan.live)
				end
			end
		end
	end
	for key, marker in markers do
		if not active[key] then
			marker:Destroy()
			markers[key] = nil
		end
	end
end

return HoloTable
