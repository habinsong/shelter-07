#!/bin/sh
# AI 슬롭 UI 금지 항목 점검. 위반이 있으면 종료 코드 1.
ROOT="$(cd "$(dirname "$0")/.." && pwd)/src"
fail=0
check() {
  hits=$(grep -rnE "$2" "$ROOT" --include='*.luau' 2>/dev/null | grep -v '^.*--ui-lint-ok')
  if [ -n "$hits" ]; then echo "[금지] $1"; echo "$hits"; fail=1; fi
}
check "UIGradient" 'UIGradient'
check "기본 폰트" 'Enum\.Font\.(Gotham|SourceSans|Legacy|Arial)'
emoji=$(python3 - "$ROOT" <<'PY'
import sys, pathlib, re
pat = re.compile('[\U0001F300-\U0001FAFF\u2600-\u27BF\u2B50]')
for f in pathlib.Path(sys.argv[1]).rglob('*.luau'):
    for i, line in enumerate(f.read_text(encoding='utf-8').splitlines(), 1):
        if pat.search(line):
            print(f"{f}:{i}:{line.strip()}")
PY
)
if [ -n "$emoji" ]; then echo "[금지] 이모지"; echo "$emoji"; fail=1; fi
check "글로우/블러 투명 카드" 'BlurEffect|GlassPanel|Glow'
check "에셋 아이콘 이미지" 'ImageLabel.*rbxassetid'
[ $fail -eq 0 ] && echo "ui_lint: 통과"
exit $fail
