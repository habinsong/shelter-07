--!strict
-- 일차별 이벤트 풀. count = 그날 발생 수, pool = 후보.
local T, L, B, S, R, H, X = "Heat", "Flood", "Blackout", "Storm", "Forecast", "Choice", "Breach"
return {
	[1] = { count = 1, pool = { H } },
	[2] = { count = 1, pool = { L, H } },
	[3] = { count = 2, pool = { L, S, H } },
	[4] = { count = 2, pool = { T, L, H, X } },
	[5] = { count = 2, pool = { T, S, H, X } },
	[6] = { count = 2, pool = { B, L, H, X } },
	[7] = { count = 2, pool = { T, B, S, H, X } },
	[8] = { count = 3, pool = { T, L, B, S, H, X } },
	[9] = { count = 2, pool = { T, L, S, H, X } },
	[10] = { count = 3, pool = { T, B, L, H, X } },
	[11] = { count = 2, pool = { S, L, H, X } },
	[12] = { count = 3, pool = { T, B, S, H, X } },
	[13] = { count = 2, pool = { T, L, H, X } },
	[14] = { count = 2, pool = { B, S, H, X } },
	[15] = { count = 2, pool = { T, H, X } },
}
