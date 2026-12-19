--!strict
-- 예보: 라디오 잡음이 변한다. 22초 안에 주파수를 맞추면 내일 이벤트 일부를 미리 본다.
local Cues = require(script.Parent.Parent.Parent.Core.Cues)
local State = require(script.Parent.Parent.Parent.Needs.State)
local Radio = require(script.Parent.Parent.Parent.Stations.Radio)

return {
	name = "Forecast",
	run = function()
		Radio.open()
		Cues.all("RadioShift")
		local t = 0
		while State.get("ForecastOpen") and t < 22 do
			task.wait(0.5)
			t += 0.5
		end
		Radio.close()
	end,
}
