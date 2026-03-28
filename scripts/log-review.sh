#!/usr/bin/env bash
# log-review.sh — 任务复盘（Task Reviewer）主动复盘脚本
# 任务完成后主动复盘，原子写入 task-reviews.md（始终）和 CONTEXT.md 待办区块（仅有改进点时）。
#
# 用法：
#   bash log-review.sh \
#     --workspace /path/to/workspace \
#     --task "任务标题" \
#     --what-done "完成了什么" \
#     --how-long "耗时" \
#     --what-worked "做得好的地方" \
#     --improvement "可改进的地方（可选，有才填）" \
#     --skills-used "用到了哪些Skill（可选）"
#
# 写入逻辑：
#   - 始终写入 {WORKSPACE}/memory/task-reviews.md（全量复盘日志，追加）
#   - 仅当有 --improvement 时，写入 {WORKSPACE}/CONTEXT.md 的 📌 待办 区块
#   - 升级机制：检查 task-reviews.md 中是否有同类改进点 ≥2 次
#             如果有，输出警告「建议升级到 lesson-keeper 三步原子操作」

set -euo pipefail

# ── 参数解析 ──────────────────────────────────────────────────────────────────
WORKSPACE=""
TASK=""
WHAT_DONE=""
HOW_LONG=""
WHAT_WORKED=""
IMPROVEMENT=""
SKILLS_USED=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --workspace)   WORKSPACE="$2";   shift 2 ;;
    --task)        TASK="$2";        shift 2 ;;
    --what-done)   WHAT_DONE="$2";   shift 2 ;;
    --how-long)    HOW_LONG="$2";    shift 2 ;;
    --what-worked) WHAT_WORKED="$2"; shift 2 ;;
    --improvement) IMPROVEMENT="$2"; shift 2 ;;
    --skills-used) SKILLS_USED="$2"; shift 2 ;;
    *) echo "未知参数：$1" >&2; exit 1 ;;
  esac
done

# ── 参数验证 ──────────────────────────────────────────────────────────────────
missing=()
[[ -z "$WORKSPACE" ]]   && missing+=("--workspace")
[[ -z "$TASK" ]]        && missing+=("--task")
[[ -z "$WHAT_DONE" ]]   && missing+=("--what-done")
[[ -z "$HOW_LONG" ]]    && missing+=("--how-long")
[[ -z "$WHAT_WORKED" ]] && missing+=("--what-worked")

if [[ ${#missing[@]} -gt 0 ]]; then
  echo "❌ 缺少必填参数：${missing[*]}" >&2
  echo "   请参阅 SKILL.md 查看完整用法。" >&2
  exit 1
fi

WORKSPACE="${WORKSPACE%/}"  # 去掉末尾斜杠
DATETIME=$(date "+%Y-%m-%d %H:%M")

# ── 文件路径 ──────────────────────────────────────────────────────────────────
REVIEWS_FILE="$WORKSPACE/memory/task-reviews.md"
CONTEXT_FILE="$WORKSPACE/CONTEXT.md"

# ── 初始化文件 ────────────────────────────────────────────────────────────────
mkdir -p "$WORKSPACE/memory"

if [[ ! -f "$REVIEWS_FILE" ]]; then
  cat > "$REVIEWS_FILE" <<'EOF'
# 任务复盘日志（Task Reviews Log）

> 每次多步任务完成后由 log-review.sh 自动写入。
> 用途：主动复盘 + 发现重复改进点时自动升级到 lesson-keeper 三步原子操作。

---
EOF
  echo "📄 已创建：$REVIEWS_FILE"
fi

# ── 第一步：追加到 task-reviews.md（始终执行）────────────────────────────────
{
  echo ""
  echo "## [$DATETIME] $TASK"
  echo "- **完成内容**：$WHAT_DONE"
  echo "- **耗时**：$HOW_LONG"
  echo "- **做得好**：$WHAT_WORKED"
  if [[ -n "$IMPROVEMENT" ]]; then
    echo "- **改进点**：$IMPROVEMENT"
  fi
  if [[ -n "$SKILLS_USED" ]]; then
    echo "- **使用Skill**：$SKILLS_USED"
  fi
  echo "---"
} >> "$REVIEWS_FILE"

echo "✅ 第一步：已追加到 $REVIEWS_FILE"

# ── 第二步：追加到 CONTEXT.md 的 📌 待办 区块（仅有改进点时执行）────────────
if [[ -n "$IMPROVEMENT" ]]; then
  if [[ ! -f "$CONTEXT_FILE" ]]; then
    cat > "$CONTEXT_FILE" <<'EOF'
# CONTEXT.md

## 📌 待办

EOF
    echo "📄 已创建：$CONTEXT_FILE"
  fi

  TODO_LINE="- 📋 [复盘待办] $TASK → 改进点：$IMPROVEMENT（$DATETIME）"

  if grep -q "📌 待办" "$CONTEXT_FILE" 2>/dev/null; then
    # 在 📌 待办 标题后的空行处插入
    awk -v line="$TODO_LINE" '
      /📌 待办/ { print; found=1; next }
      found && /^$/ { print line; found=0 }
      { print }
    ' "$CONTEXT_FILE" > "${CONTEXT_FILE}.tmp" && mv "${CONTEXT_FILE}.tmp" "$CONTEXT_FILE"
  else
    # 在文件末尾追加新的 📌 待办 区块
    printf "\n## 📌 待办\n\n%s\n" "$TODO_LINE" >> "$CONTEXT_FILE"
  fi

  echo "✅ 第二步：已将改进点追加到 $CONTEXT_FILE 的 📌 待办 区块"
else
  echo "ℹ️  第二步：已跳过（未提供 --improvement，CONTEXT.md 保持不变）"
fi

# ── 第三步：升级检查——同类改进点 ≥2 次时触发警告 ────────────────────────────
if [[ -n "$IMPROVEMENT" ]]; then
  # 取前 20 个字符作为关键词，搜索类似的改进点
  IMP_KEYWORD="${IMPROVEMENT:0:20}"

  # 统计过去有多少条类似改进点
  SIMILAR_COUNT=$(grep -c "改进点.*${IMP_KEYWORD:0:10}" "$REVIEWS_FILE" 2>/dev/null || true)

  if [[ "$SIMILAR_COUNT" -ge 2 ]]; then
    echo ""
    echo "⚠️  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "⚠️  升级警告：发现类似改进点 ≥2 次："
    echo "⚠️  关键词「${IMP_KEYWORD}」已在 task-reviews.md 出现 ${SIMILAR_COUNT} 次"
    echo "⚠️  建议升级到 lesson-keeper 三步原子操作！"
    echo "⚠️  运行：bash log-correction.sh --workspace $WORKSPACE \\"
    echo "⚠️    --title \"[任务名]\" --scene \"...\" --error \"...\" \\"
    echo "⚠️    --cause \"...\" --fix \"...\" --category \"BAD-X\""
    echo "⚠️  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  fi
fi

# ── 完成 ──────────────────────────────────────────────────────────────────────
echo ""
echo "🎯 任务复盘完成：「$TASK」"
echo "   复盘日志 → $REVIEWS_FILE"
if [[ -n "$IMPROVEMENT" ]]; then
  echo "   待办写入 → $CONTEXT_FILE（📌 待办 区块）"
fi
