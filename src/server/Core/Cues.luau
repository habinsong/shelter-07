--!strict
-- 서버 -> 클라이언트 감각 신호. 이름 + 인자. 연출은 클라이언트가 정한다.
local Ctx = require(script.Parent.Context)
local remote = Ctx.Remotes.get("Cue")

local Cues = {}

function Cues.all(name: string, ...: any)
	remote:FireAllClients(name, ...)
end

function Cues.to(player: Player, name: string, ...: any)
	remote:FireClient(player, name, ...)
end

return Cues
