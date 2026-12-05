#!/bin/sh
# Deploy the @isuyeon682 link page to https://tohui8.github.io/Isuyeon682/
# Repo: https://github.com/tohui8/Isuyeon682 (empty public repo, default branch main)
set -e
cd "$(dirname "$0")"

REPO="tohui8/Isuyeon682"
URL="https://tohui8.github.io/Isuyeon682/"

echo "1) repo check"
gh api "repos/$REPO" --jq '.full_name + " | private=" + (.private|tostring) + " | default_branch=" + .default_branch'

echo "2) remote + push"
git remote remove origin 2>/dev/null || true
git remote add origin "https://github.com/$REPO.git"
# pull existing history (e.g. an auto-created README) so the push is a fast-forward
git fetch --depth=1 origin 2>/dev/null && git -c commit.gpgsign=false merge --allow-unrelated-histories --no-edit FETCH_HEAD || true
git branch -M main
git push -u origin main

echo "3) enable Pages"
gh api -X POST "repos/$REPO/pages" -f "source[branch]=main" -f "source[path]=/" 2>&1 || \
  gh api -X PUT "repos/$REPO/pages" -f "source[branch]=main" -f "source[path]=/" 2>&1 || true

echo "4) wait for live"
for i in $(seq 1 30); do
  code=$(curl -s -o /dev/null -w '%{http_code}' "$URL")
  echo "  try $i: $code"
  [ "$code" = "200" ] && break
  sleep 10
done
gh api "repos/$REPO/pages" --jq '{status, html_url, cname}' 2>&1 || true
