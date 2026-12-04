#!/bin/sh
# hello kobato 공식 사이트 — GitHub Pages 배포
# 사용: sh hello-kobato-site/deploy.sh [저장소이름]
#   기본 저장소: hellokobato-dotcom.github.io (루트 도메인)
set -e
REPO="${1:-hellokobato-dotcom.github.io}"
OWNER="hellokobato-dotcom"
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR"

echo "1) 저장소 확인: $OWNER/$REPO"
gh repo view "$OWNER/$REPO" --json name,visibility,defaultBranchRef --jq '"  \(.name) \(.visibility) branch=\(.defaultBranchRef.name // "none")"'

echo "2) push"
git remote remove origin 2>/dev/null || true
git remote add origin "https://github.com/$OWNER/$REPO.git"
git push -u origin main --force

echo "3) Pages 켜기 (main / root)"
gh api -X POST "repos/$OWNER/$REPO/pages" \
  -f "source[branch]=main" -f "source[path]=/" 2>&1 | head -3 || true
gh api -X PUT "repos/$OWNER/$REPO/pages" \
  -f "source[branch]=main" -f "source[path]=/" 2>&1 | head -3 || true
gh api -X POST "repos/$OWNER/$REPO/pages/builds" 2>&1 | head -3 || true

echo "4) 빌드 상태"
for i in 1 2 3 4 5 6 7 8 9 10; do
  ST=$(gh api "repos/$OWNER/$REPO/pages/builds/latest" --jq '.status' 2>/dev/null || echo "?")
  echo "  build: $ST"
  [ "$ST" = "built" ] && break
  sleep 15
done

echo "5) HTTP 확인"
BASE="https://$OWNER.github.io"
[ "$REPO" != "$OWNER.github.io" ] && BASE="$BASE/$REPO"
for p in "/" "/privacy.html" "/index.html"; do
  printf "  %s -> " "$BASE$p"
  curl -s -o /dev/null -w '%{http_code}\n' -L "$BASE$p"
done
echo "사이트: $BASE/"
echo "개인정보처리방침: $BASE/privacy.html"
