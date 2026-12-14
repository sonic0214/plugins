#!/usr/bin/env bash
# 本地改完 pstack/ 后：重新生成 Claude Code 树 → 检查 → 提交推送 → 更新本机安装。
# 用法：fork/release.sh "提交说明"      （不带说明则只更新本机安装，比如合并 sync PR 之后）
set -euo pipefail
cd "$(dirname "$0")/.."
if [ $# -gt 0 ]; then
  git checkout -q main && git pull -q --ff-only origin main
  node scripts/generate-pstack-harness-trees.mjs >/dev/null
  fork/check-invariants.sh
  node scripts/check-pstack-docs.mjs | tail -1
  git add -A pstack harness/pstack fork
  git commit -q -m "$1" && git push -q origin main
  echo "已推送 $(git log --oneline -1)"
fi
claude plugin marketplace update cursor-plugins >/dev/null
# plugin update 只比版本号，fork 不改版本号，所以卸载重装来拿最新内容
claude plugin uninstall pstack@cursor-plugins >/dev/null 2>&1 || true
claude plugin install pstack@cursor-plugins 2>&1 | tail -1
f=$(find ~/.claude/plugins/cache/cursor-plugins/pstack -path '*poteto-mode/SKILL.md' | head -1)
echo "已安装：$(git rev-parse --short origin/main)，定制检查：$(grep -c 'Subagent budget\|Sonnet 5.5 is the default' "$f") 处命中"
echo "开一个新会话生效。"
