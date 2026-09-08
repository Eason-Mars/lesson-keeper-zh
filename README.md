# lesson-keeper-zh

![version](https://img.shields.io/badge/version-2.0.0-blue)

> 让每一次纠正都永久生效——不再重蹈覆辙。

专为 OpenClaw 中文用户打造的纠正持久化 Skill。被纠正一次，三处同时写入，跨会话永久生效。

---

## 功能介绍

大多数 Agent 在会话结束后就忘记了所有纠正。你告诉它同一件事两次、三次，依然没有改变。

`lesson-keeper-zh` 解决这个问题。当你纠正 Agent 时，它不只是口头承认——而是强制写入三个地方，确保教训在下次会话依然有效。当同一错误出现三次，自动将其升级为含可执行验证命令的铁律，写入你的主 Agent 配置文件。

---

## 为什么选 lesson-keeper-zh

### 强制执行，不是建议

其他 self-improvement Skill 的晋升机制是"建议"——「考虑将其升级」。  
`lesson-keeper-zh` 是强制执行：三步原子写入缺一不可，复发三次自动触发晋升，没有例外。

### OpenClaw 深度集成

专为 OpenClaw workspace 文件结构设计，直接写入：
- `memory/mistake-log.md`（错误日志）
- `CONTEXT.md` 热记忆区（下次会话立刻可见）
- `references/bad-good-examples.md`（模式库，含复发计数）

不是通用版的移植，是为 OpenClaw 用户重新设计的版本。

### 四种记录类型 + 主动复盘，一套脚本搞定

| 类型 | 触发场景 | 写入目标 |
|------|---------|---------|
| `correction` | 被纠正 | 三处原子写入 |
| `feature-request` | 功能需求 | feature-requests.md + CONTEXT |
| `error` | 命令执行失败 | memory/errors.md |
| `knowledge` | 学到新事实 | memory/learnings.md |
| **任务复盘** | 多步任务完成后主动复盘 | task-reviews.md（始终）+ CONTEXT.md 待办（有改进点时）|

### 附带 OpenClaw 专属触发测试工具

ClawHub 上**唯一**附带 OpenClaw 兼容触发评测工具的 Skill：
- `run_eval_openclaw.py` — 测试 Skill 触发准确率
- `run_loop_openclaw.py` — 自动迭代优化 description

官方 `run_loop.py` 在 OpenClaw 环境里 recall 卡 0%，这是唯一的修复版本。

### 经过验证

- ✅ 17/17 assertions 100% 通过
- ✅ 触发测试 20/20 满分（3轮迭代验证）

---

## 安装

```bash
# 通过 ClawHub
npx clawhub@latest install lesson-keeper-zh

# 手动安装
git clone https://github.com/Eason-Mars/lesson-keeper-zh \
  ~/.openclaw/workspace/.agents/skills/lesson-keeper-zh
```

---

## 快速上手

### 被纠正时

```bash
bash ~/.openclaw/workspace/.agents/skills/lesson-keeper-zh/scripts/log-correction.sh \
  --type correction \
  --workspace ~/.openclaw/workspace \
  --title "路由规则违反" \
  --scene "自己修改了代码，没有派给专门的 Agent" \
  --error "绕过了路由规则" \
  --cause "认为'只改两行'不需要路由" \
  --fix "代码改动无论大小，一律走路由，不存在例外" \
  --category "routing"
```

### 记录功能需求

```bash
bash ~/.openclaw/workspace/.agents/skills/lesson-keeper-zh/scripts/log-correction.sh \
  --type feature-request \
  --workspace ~/.openclaw/workspace \
  --title "推送完成后自动发 DM 摘要" \
  --need "每次任务完成后，自动发一条执行摘要到 DM" \
  --scene "不用去群里找结果，DM 直接看到" \
  --priority high \
  --impl "在 pipeline 末尾增加 notify_dm() 步骤"
```

### 记录执行错误

```bash
bash ~/.openclaw/workspace/.agents/skills/lesson-keeper-zh/scripts/log-correction.sh \
  --type error \
  --workspace ~/.openclaw/workspace \
  --title "脚本执行超时" \
  --error "exit code 1: Connection timed out after 30s" \
  --context "script: fetch.py, URL: example.com"
```

### 任务完成后主动复盘

```bash
bash ~/.openclaw/workspace/.agents/skills/lesson-keeper-zh/scripts/log-review.sh \
  --workspace ~/.openclaw/workspace \
  --task "生成 A 股周报" \
  --what-done "生成 5 支股票研报，含 ATR/MA/RSI 指标，推送到研究院群" \
  --how-long "约12分钟" \
  --what-worked "Pathfinder 直接调用，流水线全程无返工" \
  --improvement "下次先确认数据源连接状态，避免中途超时" \
  --skills-used "lesson-keeper-zh"
```

同类改进点 ≥2 次时，脚本自动输出升级警告，提示升级到 `log-correction.sh` 三步原子操作。

---

## 自动晋升机制

当同一错误模式在 `bad-good-examples.md` 中**复发 ≥ 3 次**，自动触发晋升协议：

1. **写入主 Agent 配置文件**（AGENTS.md / CLAUDE.md 等），格式：
   ```
   **触发条件**：[何时触发]
   **规则**：[不得做什么]
   **验证**：`grep -r "关键词" 文件路径`（可执行命令）
   ```
2. **CONTEXT.md 标注** `⚠️ IRON RULE`
3. **bad-good-examples 更新**状态为「已升级为铁律」

晋升后的规则含具体 `grep` 验证命令——可以实际运行检验是否执行，不是可忽视的建议。

---

## 评测工具（OpenClaw 专属）

```bash
# 测试你写的 Skill 触发准确率
python3 ~/.openclaw/workspace/.agents/skills/lesson-keeper-zh/scripts/run_eval_openclaw.py \
  --eval-set your-evals.json \
  --skill-path ~/.openclaw/workspace/.agents/skills/your-skill \
  --model claude-sonnet-4-5 \
  --runs-per-query 3 \
  --verbose

# 自动迭代优化 description（最多5轮）
python3 ~/.openclaw/workspace/.agents/skills/lesson-keeper-zh/scripts/run_loop_openclaw.py \
  --eval-set your-evals.json \
  --skill-path ~/.openclaw/workspace/.agents/skills/your-skill \
  --model claude-sonnet-4-5 \
  --max-iterations 5
```

eval set 格式（`evals.json`）：
```json
[
  {"query": "用户会说的话", "should_trigger": true},
  {"query": "不相关的请求", "should_trigger": false}
]
```

---

## 致谢

参考并借鉴了 [@pskoett](https://clawhub.ai/pskoett/self-improving-agent) 在 ClawHub 上的 `self-improving-agent`。  
在此基础上增加了 OpenClaw 深度集成、强制执行机制和完整测试覆盖。

---

## License

MIT

## 更新日志

### v2.0.0 (2026-04-05)
- 新增主动反思机制：主动发现改进机会，通过`memory/improvement-proposals.md` / `memory/completed-improvements.md`提交给用户确认
- 核心铁律：提案 ≠ 执行，永远等待显式批准后才能动手

### v1.1.0 (2026-03-28)
- 新增任务回顾模块，支持任务完成后的主动复盘
- `log-review.sh` 原子写入 task-reviews.md + CONTEXT.md
- 自动升级机制：同一改进点出现 ≥2 次 → 触发 lesson-keeper 三步原子操作

### v1.0.0（初始版本）
- 核心 lesson-keeper：三步原子写入（错误日志 + CONTEXT + 好坏示例库）
- `log-correction.sh` 支持 4 种模式：correction / feature-request / error / knowledge
- 晋升协议：同一错误出现 ≥3 次 → 自动升级为铁律
