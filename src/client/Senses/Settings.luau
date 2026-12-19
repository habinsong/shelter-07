--!strict
-- 클라이언트 감각 설정(0~1). 소리, 진동, 화면 흔들림을 따로 조절한다. 화면은 Ui/SettingsPanel.
local Settings = {
	sound = 1,
	intensity = 0.7, -- 진동(햅틱) 세기
	shake = 1,
}

local listeners: { () -> () } = {}

function Settings.onChange(fn: () -> ())
	table.insert(listeners, fn)
end

function Settings.set(key: string, value: number)
	(Settings :: any)[key] = value
	for _, fn in listeners do
		fn()
	end
end

return Settings
