#!/usr/bin/env bash
# 拉 cursor/plugins 上游更新，合到 sync 分支，开 PR 到自己的 fork 等 review。
# 用法：fork/sync-upstream.sh          有更新就开 PR；没有就退出
#      fork/sync-upstream.sh --dry    只打印上游改了什么，不建分支
set -euo pipefail
cd "$(dirname "$0")/.."
REPO=sonic0214/plugins
git fetch -q upstream
git fetch -q origin
base=$(git merge-base origin/main upstream/main)
n_all=$(git rev-list --count origin/main..upstream/main)
n_ps=$(git rev-list --count origin/main..upstream/main -- pstack)
if [ "$n_all" -eq 0 ]; then echo "上游没有新提交"; exit 0; fi
echo "上游新提交 $n_all 个，其中 $n_ps 个动了 pstack/"
report=$(mktemp)
{
  echo "## 上游 pstack 更新（$n_ps 个提交）"
  echo
  git log --no-merges --format='- `%h` %s（%an, %ad）' --date=short origin/main..upstream/main -- pstack | head -80
  echo
  echo "## 改动的 pstack 文件"
  echo
  echo '```'
  git diff --stat "$base" upstream/main -- pstack ':!pstack/docs/guide/images' | tail -40
  echo '```'
  echo
  echo "## 与本 fork 定制重叠的文件（重点看）"
  echo
  ours=$(git diff --name-only "$base" origin/main -- pstack | sort)
  theirs=$(git diff --name-only "$base" upstream/main -- pstack | sort)
  overlap=$(comm -12 <(echo "$ours") <(echo "$theirs"))
  if [ -n "$overlap" ]; then echo "$overlap" | sed 's/^/- /'; else echo "无"; fi
} > "$report"
if [ "${1:-}" = "--dry" ]; then cat "$report"; exit 0; fi
if [ "$n_ps" -eq 0 ]; then echo "pstack 没变，照样同步其他插件的更新"; fi
br="sync/upstream-$(date +%Y%m%d-%H%M)"
git checkout -q -b "$br" origin/main
if ! git merge --no-ff --no-edit -q upstream/main; then
  # 生成树的冲突一律丢掉，后面重新生成
  git checkout -q --theirs -- harness/pstack 2>/dev/null || true
  git add harness/pstack 2>/dev/null || true
  left=$(git diff --name-only --diff-filter=U)
  if [ -n "$left" ]; then
    echo "以下源文件冲突，需要手工解决（分支 $br 保留在冲突状态）："; echo "$left"
    { echo; echo "## 合并冲突（需手工解决）"; echo "$left" | sed 's/^/- /'; } >> "$report"
    cp "$report" .git/pstack-sync-report.md; echo "报告：$(pwd)/.git/pstack-sync-report.md"
    exit 2
  fi
  git commit -q --no-edit
fi
node scripts/generate-pstack-harness-trees.mjs >/dev/null
git add -A harness/pstack
git diff --cached --quiet || git commit -q -m "chore(pstack): regenerate harness tree after upstream sync"
inv=$(fork/check-invariants.sh 2>&1) && inv_ok=1 || inv_ok=0
{ echo; echo "## fork 定制检查"; echo; echo '```'; echo "$inv"; echo '```'; } >> "$report"
docs=$(node scripts/check-pstack-docs.mjs 2>&1 | tail -3)
{ echo; echo "## 文档检查"; echo; echo '```'; echo "$docs"; echo '```'; } >> "$report"
if [ "${SYNC_NO_PUSH:-0}" = 1 ]; then cat "$report"; git checkout -q main; exit 0; fi
git push -q -u origin "$br"
title="sync: upstream cursor/plugins ($n_ps pstack commits)"
[ $inv_ok -eq 0 ] && title="$title ⚠️ fork 定制被覆盖"
gh pr create --repo "$REPO" --base main --head "$br" --title "$title" --body-file "$report"
git checkout -q main
