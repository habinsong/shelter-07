--!strict
-- 공동 식탁. 식사 판정은 Healing/Meal에 두고 소품은 상태만 읽는다.
local RunService = game:GetService("RunService")
local Ctx = require(script.Parent.Parent.Core.Context)
local State = require(script.Parent.Parent.Needs.State)
local LampRig = require(script.Parent.LampRig)
local Build = require(script.Parent.Build)
local Models = require(script.Parent.Models)
local Type = require(Ctx.Shared.Config.Typography)

local MessTable = {}
local journal: SurfaceGui? = nil

-- GLB의 일지와 인화지 중심을 기준으로 맞추면 Studio 삽입 회전이나 패키지 피벗에 의존하지 않는다.
local function arrange(parent: Model): Model
	local top = Models.mesh(parent.Table, "Table_Top")
	local surface = CFrame.new(top.Position + Vector3.yAxis * (top.Size.Y / 2))
	local props = Models.spawn(parent, "MessTable", surface)
	local page = Models.mesh(props, "Log_Ivory")
	local origin = page.CFrame
	local target = surface * CFrame.new(1.993, 0.199, 1.213) * CFrame.Angles(0, math.pi, 0)
	local prints = Build.model(parent, "InstantPhotos")
	local back = Models.mesh(props, "Photo_White").CFrame
	local posts = Models.mesh(parent.Hammock, "Hammock_Posts")
	local wall = CFrame.new(posts.Position.X, posts.Position.Y + posts.Size.Y / 2 + 1.46, 13.905)
		* CFrame.Angles(-math.pi / 2, 0, 0)
	for _, part in props:GetDescendants() do
		if part:IsA("MeshPart") then
			part.CanQuery = false
			if part.Name:match("^Photo_") then
				part.CFrame = wall * back:ToObjectSpace(part.CFrame)
				part.Parent = prints
			else
				part.CFrame = target * origin:ToObjectSpace(part.CFrame)
			end
		end
	end
	return props
end

local function makeJournal(props: Model)
	local page = Models.mesh(props, "Log_Ivory")
	local plane = Build.part(
		props,
		"DailyLog",
		Vector3.new(1.8, 1.27, 0.01),
		CFrame.new(page.Position + Vector3.yAxis * 0.019)
			* CFrame.Angles(0, math.rad(171), 0)
			* CFrame.Angles(math.pi / 2, 0, 0),
		Color3.new(1, 1, 1),
		nil,
		{ CanCollide = false, Transparency = 1 }
	)
	plane.CanQuery = false
	plane.CanTouch = false
	plane:AddTag("DoyunJournal")
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(900, 635)
	gui.LightInfluence = 0.65
	gui.Parent = plane
	journal = gui
end

function MessTable.recordDay(day: number, food: number)
	local gui = journal
	if not gui then
		return
	end
	if day == 1 then
		gui:ClearAllChildren()
	end
	local name = "Day" .. day
	if gui:FindFirstChild(name) then
		return
	end
	local row = Instance.new("TextLabel")
	row.Name = name
	row.Size = UDim2.fromOffset(347, 53)
	row.Position = UDim2.fromOffset(if day <= 8 then 55 else 508, 64 + (day - 1) % 8 * 59.5)
	row.FontFace = Type.body
	row.TextSize = 43
	row.TextColor3 = Color3.fromHex("403933")
	row.BackgroundTransparency = 1
	row.Text = ("%02d일   식량 %d"):format(day, math.round(food))
	row.Parent = gui
end

local function lantern(props: Model)
	local glass = Models.mesh(props, "Lamp_Glass")
	local off = glass.Color
	local light = Instance.new("PointLight")
	light.Name = "EmergencyLight"
	light.Range = 11
	light.Brightness = 2.4
	light.Color = Color3.fromRGB(255, 186, 107)
	light.Shadows = false
	light.Parent = glass
	local function update()
		local dark = RunService:IsRunning() and LampRig.isDark()
		light.Enabled = dark
		glass.Color = if dark then Color3.fromRGB(255, 220, 142) else off
		glass.Material = if dark then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	update()
	if RunService:IsRunning() then
		local state = State.folder()
		local blackout = state:GetAttributeChangedSignal("Blackout"):Connect(update)
		local power = state:GetAttributeChangedSignal("Power"):Connect(update)
		props.Destroying:Connect(function()
			blackout:Disconnect()
			power:Disconnect()
		end)
	end
end

local function provisions(props: Model, parent: Model)
	local cans: { [MeshPart]: number } = {}
	local soup: { [MeshPart]: CFrame } = {}
	local bowls: { MeshPart } = {}
	for _, part in props:GetDescendants() do
		if part:IsA("MeshPart") then
			local index = part.Name:match("^Tin(%d+)_")
			if index then
				cans[part] = tonumber(index) :: number
			elseif part.Name:match("^Soup_") then
				soup[part] = part.CFrame
			end
		end
	end
	for i = 1, 4 do
		table.insert(bowls, Models.mesh(parent["Bowl" .. i], "Bowl_Soup"))
	end
	local vent = Instance.new("Attachment")
	vent.Position = Vector3.yAxis * 0.08
	vent.Parent = Models.mesh(props, "Soup_Stew")
	local steam = Instance.new("ParticleEmitter")
	steam.Name = "SupperSteam"
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Rate = 9
	steam.Speed = NumberRange.new(0.55, 0.88)
	steam.Lifetime = NumberRange.new(1.2, 1.9)
	steam.SpreadAngle = Vector2.new(18, 18)
	steam.Acceleration = Vector3.new(0.12, 0.34, 0)
	steam.Rotation = NumberRange.new(0, 360)
	steam.RotSpeed = NumberRange.new(-38, 38)
	steam.Size = NumberSequence.new(0.37, 1.22)
	steam.Color = ColorSequence.new(Color3.fromRGB(255, 241, 217))
	steam.Transparency = NumberSequence.new(0.58, 1)
	steam.Enabled = false
	steam.Parent = vent

	local function update()
		local food = State.get("Food") or Ctx.Balance.Start.Food
		local count = math.ceil(food * 6 / 100)
		for part, i in cans do
			part.Transparency = if i <= count then 0 else 1
		end
		local drop = Vector3.yAxis * (0.48 * (1 - food / 100))
		for part, full in soup do
			part.CFrame = full - drop
			part.Transparency = if food > 0 then 0 else 1
		end
		for _, bowl in bowls do
			bowl.Transparency = if food > 0 then 0 else 1
		end
		steam.Enabled = food > 0 and State.get("Phase") == "Night" and State.get("RunActive") == true
		if not steam.Enabled then
			steam:Clear()
		end
	end
	update()
	if RunService:IsRunning() then
		local state = State.folder()
		for _, key in { "Food", "Phase", "RunActive" } do
			local conn = state:GetAttributeChangedSignal(key):Connect(update)
			props.Destroying:Once(function()
				conn:Disconnect()
			end)
		end
	end
end

function MessTable.build(parent: Model)
	local props = arrange(parent)
	makeJournal(props)
	lantern(props)
	provisions(props, parent)
end

return MessTable
