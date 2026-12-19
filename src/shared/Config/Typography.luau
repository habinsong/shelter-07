--!strict
-- 폰트는 한 종류만 쓴다. 기본 Gotham/SourceSans 금지(ui_lint).
-- 한글 렌더링 확인 후 확정(PRD/06-ui-ux/anti-slop.md).
return {
	stencil = Font.new("rbxasset://fonts/families/GothicA1.json", Enum.FontWeight.Bold),
	body = Font.new("rbxasset://fonts/families/GothicA1.json", Enum.FontWeight.Regular),
	sizes = { small = 18, medium = 24, large = 56 },
}
