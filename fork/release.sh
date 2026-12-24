#!/usr/bin/env bash
# sstack 发布：本机从本地文件夹 ~/Project/sstack 安装（marketplace sonic-plugins 指向本地路径，不走网络）。
# 用法：fork/release.sh "提交说明"   改了 pstack/ 之后：生成、检查、提交、推送备份、重装
#      fork/release.sh              在 GitHub 合并了 sync PR 之后：拉最新、重装
set -euo pipefail
# claude 装在 ~/.local/bin，经 SSH 跑时 PATH 里没有它
export PATH="$HOME/.local/bin:$PATH"
cd "$(dirname "$0")/.."
git checkout -q main
git pull -q --ff-only origin main || echo "（拉取失败，按本地 main 继续）"
node scripts/generate-pstack-harness-trees.mjs >/dev/null
fork/check-invariants.sh
node scripts/check-pstack-docs.mjs | tail -1
if [ $# -gt 0 ]; then
  git add -A pstack harness/pstack fork .claude-plugin scripts/generate-pstack-harness-trees.mjs
  git commit -q -m "$1" || echo "（没有可提交的改动）"
  git push -q origin main || echo "（推送失败，本机照装；网络好了再 git push）"
fi
if [ -n "$(git status --porcelain -- pstack harness/pstack)" ]; then
  echo "pstack/ 有未提交改动，先带提交说明运行"; exit 1
fi
claude plugin marketplace update sonic-plugins >/dev/null
# plugin update 只比版本号，fork 不改版本号，所以卸载重装来拿最新内容
claude plugin uninstall sstack@sonic-plugins >/dev/null 2>&1 || true
claude plugin install sstack@sonic-plugins 2>&1 | tail -1
# Codex：同样卸载重装。Orca 用独立的 CODEX_HOME，默认目录与 Orca 目录的 config.toml 都要登记
if command -v codex >/dev/null; then
  for h in "$HOME/.codex" "$HOME/Library/Application Support/orca/codex-accounts"/*/home; do
    [ -f "$h/config.toml" ] || continue
    /usr/bin/grep -q 'sstack@sonic-plugins' "$h/config.toml" || continue
    CODEX_HOME="$h" codex plugin remove sstack@sonic-plugins >/dev/null 2>&1 || true
    CODEX_HOME="$h" codex plugin add sstack@sonic-plugins >/dev/null && echo "Codex 已重装：$h"
  done
fi
f=$(find ~/.claude/plugins/cache/sonic-plugins/sstack -path '*poteto-mode/SKILL.md' | head -1)
echo "已安装 $(git rev-parse --short HEAD)，定制命中 $(grep -c 'Subagent budget\|Sonnet 5.5 is the default' "$f") 处。开新会话生效。"
