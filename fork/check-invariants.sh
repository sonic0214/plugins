#!/usr/bin/env bash
# 检查 fork 的定制是否还在（上游合并后可能被覆盖）。不过就非零退出。
set -u
cd "$(dirname "$0")/.."
fail=0
need() { # file pattern description
  if ! /usr/bin/grep -q -- "$2" "$1"; then echo "MISSING: $3 ($1)"; fail=1; fi
}
need pstack/skills/poteto-mode/SKILL.md "## Subagent budget" "Subagent budget 章节"
need pstack/skills/poteto-mode/SKILL.md "Sonnet 5.5 is the default for every role" "Sonnet 默认模型规则"
need pstack/skills/setup-pstack/SKILL.md "subagent cap: 2" "setup 写入 subagent cap"
need pstack/skills/setup-pstack/SKILL.md "swarm workers: claude-sonnet-5-5-medium" "setup 默认 swarm 用 Sonnet"
need .claude-plugin/marketplace.json '"name": "sonic-plugins"' "marketplace 名为 sonic-plugins"
need pstack/plugin.json '"name": "sstack"' "Claude Code 插件名为 sstack"
need pstack/agents/poteto-agent.md "model: claude-sonnet-5-5-high" "poteto-agent 默认 Sonnet"
need scripts/generate-pstack-harness-trees.mjs "allow_implicit_invocation: false" "生成 Codex 隐藏标记"
need pstack/skills/start/SKILL.md "## 先分流" "起手入口 start"
need pstack/skills/start/SKILL.md "停下来等本人回" "start 先和本人确认在哪一步"
need pstack/skills/start/SKILL.md "## 留痕" "start 留痕"
need pstack/skills/poteto-mode/SKILL.md "Leave a trace" "poteto-mode 留痕"
# 本 fork 删掉的 skill，上游合并后不许回来
for gone in make-bot-ui; do
  [ -e "pstack/skills/$gone" ] && { echo "REMOVED SKILL CAME BACK: $gone"; fail=1; }
done
# 上游新增的 Opus 默认值（排除升级规则与迁移说明里的合法提及）
hits=$(/usr/bin/grep -rn "default \`claude-opus\|use \`claude-opus\|runs on \`claude-opus" pstack/skills pstack/agents 2>/dev/null)
if [ -n "$hits" ]; then echo "UPSTREAM OPUS DEFAULT:"; echo "$hits"; fail=1; fi
hits=$(/usr/bin/grep -rln "Spawn all N\|fan subagents out\|in parallel subagents" pstack/skills 2>/dev/null | /usr/bin/grep -v "skills/\(swarm\|arena\)/")
if [ -n "$hits" ]; then echo "NEW FAN-OUT TEXT (check against Subagent budget):"; echo "$hits"; fail=1; fi
[ $fail -eq 0 ] && echo "fork invariants OK"
exit $fail
