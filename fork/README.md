# sstack：sonic0214 自己的 stack（基于 pstack）

上游是 `cursor/plugins`（remote `upstream`），本仓是 `sonic0214/plugins`（remote `origin`），本地在 `~/Project/sstack`。marketplace 名改为 `sonic-plugins`，Claude Code 里插件全名是 `sstack@sonic-plugins`。只改 `pstack/`，其他插件原样跟上游。

## 本 fork 的定制

| # | 改动 | 落点 |
|---|---|---|
| 1 | Subagent budget：默认主会话干活，每任务最多 2 个 subagent，面板 2 席，验证在主会话 | `pstack/skills/poteto-mode/SKILL.md` §Subagent budget，及各 playbook / skill 的扇出点 |
| 2 | 所有角色默认 Sonnet 5.5（代码/判断 high，轻活/验证 medium）；Opus 只在点名或 Sonnet 连败两次后上 | 同上 §Subagents，`setup-pstack` 默认表，`agents/poteto-agent.md` |
| 3 | Codex 隐藏：只能手动调用的 skill 生成 `agents/openai.yaml`，Codex 里不占上下文，`$sstack:<名字>` 照常可用 | `scripts/generate-pstack-harness-trees.mjs` |
| 4 | 起手入口 `start`：摆出六步各到哪了，和本人确认在哪一步、建议用哪个 skill，一步一步捋清楚再开工；`start` 和 `poteto-mode` 结尾都写用了什么、跳过什么 | `pstack/skills/start/SKILL.md`，`poteto-mode/SKILL.md` §Writing the reply，`pstack/README.md` 一行 |
| 5 | 删掉用不上的 skill：`make-bot-ui`（只给 Grok Bot 用） | `pstack/skills/`，名单在 `fork/check-invariants.sh` |

`fork/check-invariants.sh` 校验这些定制还在，上游合并后被覆盖会报出来。新增定制时同步在里面加一行检查。

## 三个脚本

| 场景 | 命令 |
|---|---|
| 看上游改了什么（不动任何东西） | `fork/sync-upstream.sh --dry` |
| 同步上游：建 `sync/upstream-*` 分支、合并、重新生成、跑检查、开 PR 到本 fork | `fork/sync-upstream.sh` |
| 自己改了 `pstack/`：生成、检查、提交推送、更新本机安装 | `fork/release.sh "feat(pstack): …"` |
| 在 GitHub 合并了 sync PR 后，只更新本机安装 | `fork/release.sh` |

改 `pstack/` 后必须重新生成 `harness/pstack/`（Claude Code 装的是这棵生成树），`release.sh` 和 `sync-upstream.sh` 都会自动做。`claude plugin update` 只比版本号，fork 不改版本号，所以 `release.sh` 用卸载重装来更新本机，Claude Code 和 Codex（含 Orca 的独立 `CODEX_HOME`）一起装。
