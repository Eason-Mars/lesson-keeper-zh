---
name: lesson-keeper-zh
description: >
  当你或你的 Agent 被纠正、犯错、或需要持久记录教训/功能需求/错误/知识更新时使用此 Skill。
  专为 OpenClaw 深度集成——不同于通用版，lesson-keeper-zh 强制执行三步原子写入，确保纠正跨会话生效，
  并在同一错误复发 3 次后自动将其升级为含可执行验证命令的铁律，写入你的主 Agent 配置文件。
  触发词：「记录一下」「我刚才说错了」「这是第三次了」「不要忘记」「功能需求」「我已经说过了」「这个问题又出现了」
---

# Lesson Keeper（中文版）

> **为什么需要这个 Skill**：只在对话里被纠正是不够的——纠正会随着会话结束而消失。只写入一个地方会形成信息孤岛。只有同时写入三个地方——错误日志（记录发生了什么）、热记忆（下次不要重犯）、模式库（是否反复出现）——才能产生持久的行为改变。

---

## 快速参考

| 场景 | 操作 | 脚本快捷命令 |
|------|------|------------|
| 被用户纠正 | 三步原子操作（见下方） | `log-correction.sh --title ... --scene ... --error ... --cause ... --fix ... --category <类型>` |
| 命令/脚本失败 | 记录错误 + 根因 | `log-correction.sh --type error` |
| 发现更好的做法 | 添加 GOOD 条目 | 手动编辑 `references/bad-good-examples.md` |
| 用户提出功能需求 | 记录需求 + 在 CONTEXT 留痕 | `log-correction.sh --type feature-request --title ... --need ... --scene ... --priority ... --impl ...` |
| exec 命令失败（非零退出码） | 记录错误上下文 | `log-correction.sh --type error --title ... --error ... --context ...` |
| 新事实/知识更新 | 写入学习记录 | `log-correction.sh --type knowledge --title ... --fact ... --source ...` |
| BAD 条目复发次数 ≥ 3 | 晋升为铁律 | 见 [promotion-rules.md](references/promotion-rules.md) |
| 每周复盘 | 周扫描 | 读取 `references/bad-good-examples.md`，核查所有 BAD 条目 |

脚本路径：`~/.openclaw/workspace/.agents/skills/lesson-keeper-zh/scripts/log-correction.sh`

---

## 三步原子操作

被纠正时，以下三步必须在同一个会话轮次内全部完成。以下说明**每一步不可跳过的原因**：

**第一步 — `memory/mistake-log.md`**：详细记录。没有这步，根因会丢失。未来的复盘需要这些上下文来理解规律，而不只是症状。

**第二步 — `CONTEXT.md` 教训区**：热记忆。这个文件每次会话都会被读取。没有这步，下一次会话完全不知道这次纠正的存在——Agent 从零开始，重蹈覆辙。

**第三步 — `references/bad-good-examples.md`**：模式追踪器。没有这步，就无法检测复发。三次看起来毫无关联的错误，如果根因相同，也只会显示为三次独立事件——直到复发次数揭示规律。

**三步全做，或者一步都不算完成。** 部分记录感觉像修复，但实际上不是。

### 快捷方式：使用脚本（推荐）

调用脚本是执行三步操作的首选方式——更快、原子化、消除格式错误。

```bash
bash ~/.openclaw/workspace/.agents/skills/lesson-keeper-zh/scripts/log-correction.sh \
  --workspace ~/.openclaw/workspace \
  --title "跳过路由步骤" \
  --scene "直接处理任务而不是路由给对应的 Agent" \
  --error "违反路由规则：X 类型任务应该给 Agent Y" \
  --cause "以为「只是两行代码」" \
  --fix "已识别违规，后续将正确路由" \
  --category "routing"
```

脚本原子化处理所有三步写入。条目格式详见 [logging-formats.md](references/logging-formats.md)。

对于**功能需求**，使用 `--type feature-request` 变体——它会写入 `feature-requests.md` 并在 `CONTEXT.md` 留痕，确保需求跨会话存活：

```bash
bash ~/.openclaw/workspace/.agents/skills/lesson-keeper-zh/scripts/log-correction.sh \
  --type feature-request \
  --workspace ~/.openclaw/workspace \
  --title "pipeline 完成后自动发送摘要" \
  --need "pipeline 完成后，自动发一条简短摘要给用户" \
  --scene "用户希望直接在当前频道看到结果，不用去找" \
  --priority high \
  --impl "在 pipeline 脚本末尾增加 notify_user() 步骤"
```

---

## 触发检测

自动识别以下信号并立即行动：

| 信号 | 类型 | 操作 |
|------|------|------|
| 「不对/错了/你又这样了」| 纠正 | 三步原子操作 |
| 非零退出 / 脚本报错 | 失败 | 写 `mistake-log.md` 条目 |
| 「我希望你能……/能不能也……」| 功能需求 | `memory/feature-requests.md` |
| 用户提供 Agent 不知道的信息 | 知识空白 | 在 `bad-good-examples.md` 加 GOOD 条目 |
| 「我已经告诉你了」| 复发 | 检查复发次数，考虑晋升 |
| BAD 条目计数达到 3 | 晋升阈值 | 晋升为铁律（见 references/） |

---

## 晋升协议概述

当某个 BAD 模式的「复发次数」达到 **3** 时，说明该错误已无法通过记录来修复——它需要成为不可绕过的铁律。

**为什么是 3 次？** 一次是失误。两次是警告。三次意味着行为已结构化编码，需要结构性干预。

**晋升操作**（在检测到的同一轮次内完成）：
1. 在 Agent 主配置文件（如 `AGENTS.md`、`CLAUDE.md`、`.cursorrules`）中添加硬编码检查点
2. 在 `CONTEXT.md` 教训区将对应条目加粗标记为 `⚠️ 铁律`
3. 在 BAD 条目中标记已晋升及日期

完整协议：[references/promotion-rules.md](references/promotion-rules.md)

---

## 路径约定

每个 Agent 维护自己的数据文件。`{WORKSPACE}` 变量按 Agent 解析：

| 文件 | 路径 |
|------|------|
| 错误日志 | `{WORKSPACE}/memory/mistake-log.md` |
| 模式库 | `{WORKSPACE}/references/bad-good-examples.md` |
| 功能需求 | `{WORKSPACE}/memory/feature-requests.md` |
| 热记忆 | `{WORKSPACE}/CONTEXT.md` → 教训区 |

**默认工作区**：`~/.openclaw/workspace`（通过 `--workspace` 指定你的项目根目录）。

**通用场景**：如果没有工作区配置，默认将 `{WORKSPACE}` 设为项目根目录下的 `.learnings/`。

---

## 周复盘协议

每周执行一次（或在收到明确复盘请求时）：

1. 完整读取 `references/bad-good-examples.md`
2. 针对每个 BAD 条目：本周这个模式是否出现过？
   - ✅ 未出现 → 记录「通过」
   - ❌ 出现了 → 执行三步原子操作，增加复发次数
3. 检查是否有条目复发次数 ≥ 3 → 如有则晋升
4. 扫描 `memory/feature-requests.md` 中待处理的需求，看是否有可推进的
5. 将周总结写入 `memory/YYYY-MM-DD.md`

---

## 跨 Agent / 多 Agent 说明

- QC 子 Agent 输出时，检查结果中是否出现已知的 BAD 模式
- 如果子 Agent 在多个会话中表现出相同的错误类型，建议在该 Agent 的配置文件中推动铁律晋升
- 每月统计复发次数 ≥ 3 的 Agent，批量推动铁律晋升
