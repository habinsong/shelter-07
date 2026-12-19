--!strict
-- 서버 모듈이 공유하는 얇은 참조 묶음. 상태는 갖지 않는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

return {
	Shared = Shared,
	Remotes = require(Shared.Net.Remotes),
	Balance = require(Shared.Config.Balance),
	Palette = require(Shared.Config.Palette),
	Signal = require(Shared.Util.Signal),
}
