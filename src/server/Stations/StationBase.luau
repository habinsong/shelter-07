--!strict
-- 스테이션 공통: ProximityPrompt, 쿨다운, 위상 게이트, AR 태그.
local CollectionService = game:GetService("CollectionService")
local Ctx = require(script.Parent.Parent.Core.Context)
local State = require(script.Parent.Parent.Needs.State)

export type Cfg = {
	action: string,
	object: string?,
	hold: number,
	cooldown: number?,
	nightOnly: boolean?,
	lobby: boolean?,
	enabled: (() -> boolean)?,
	onTrigger: (player: Player, part: Part) -> (),
}

local StationBase = {}
local registry: { { prompt: ProximityPrompt, cfg: Cfg, cooling: boolean, coolGen: number } } = {}

local function isNight(): boolean
	local ph = State.get("Phase")
	return ph == "Dusk" or ph == "Night"
end

local function allowed(cfg: Cfg): boolean
	if cfg.lobby then
		return State.get("Phase") == "Lobby"
	end
	if not State.get("RunActive") then
		return false
	end
	if cfg.nightOnly and not isNight() then
		return false
	end
	if cfg.enabled and not cfg.enabled() then
		return false
	end
	return true
end

function StationBase.attach(part: Part, cfg: Cfg): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = cfg.action
	prompt.ObjectText = cfg.object or ""
	prompt.HoldDuration = cfg.hold
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = part
	local entry = { prompt = prompt, cfg = cfg, cooling = false, coolGen = 0 }
	table.insert(registry, entry)
	prompt.Destroying:Connect(function()
		local idx = table.find(registry, entry)
		if idx then
			table.remove(registry, idx)
		end
	end)
	prompt.Triggered:Connect(function(player)
		if
			entry.cooling
			or not allowed(cfg)
			or player:GetAttribute("Downed")
			or (not cfg.lobby and not player:GetAttribute("InRun"))
		then
			return
		end
		cfg.onTrigger(player, part)
		if (cfg.cooldown or 0) > 0 then
			entry.cooling = true
			entry.coolGen += 1
			local gen = entry.coolGen
			prompt.Enabled = false
			task.delay(cfg.cooldown :: number, function()
				if entry.coolGen == gen then
					entry.cooling = false
				end
			end)
		end
	end)
	return prompt
end

function StationBase.refresh()
	for _, e in registry do
		e.prompt.Enabled = not e.cooling and allowed(e.cfg)
	end
end

-- 수치가 낮은 스테이션을 AR 렌즈에 보이게 표시한다.
function StationBase.arMark(part: Part, need: string)
	local low = (State.get(need) or 100) < 45
	if low then
		part:SetAttribute("ArKind", "Need")
		CollectionService:AddTag(part, "ArTag")
	else
		CollectionService:RemoveTag(part, "ArTag")
	end
end

function StationBase.reset()
	for _, e in registry do
		e.coolGen += 1
		e.cooling = false
	end
end

return StationBase
