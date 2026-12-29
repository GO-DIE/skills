#!/bin/bash
# skills-repair.sh —— 幂等补链/修链：机械白名单内的写操作，遇实体拒绝覆盖
# 白名单（只碰软链）：
#   ① canonical 里存在但目标 harness 目录缺链 -> 建链（绝对路径）
#   ② 目标目录里指向 canonical 内部的死链/错链 -> unlink 后重建
# 红线（绝不碰）：
#   ③ 同名实体目录 -> 不覆盖、不删除，只报告并计为失败（退出码非零）
#   ④ harness 自产目录（.开头）、canonical 之外的链、独立实体 -> 不动
# 用法:
#   bash skills-repair.sh <skill名> [目标目录...]   # 修单个 skill
#   bash skills-repair.sh --all [目标目录...]       # 修 canonical 全部 skill
#   不给目标目录时，自动发现 $HOME 下一/二层名为 skills 的目录（同 doctor）
# 退出码: 0 = 全部就绪或已修复；1 = 有需要人工处理的冲突/错误
# 兼容性注意：变量展开一律写成 ${var}——bash 3.2（macOS 自带）在无大括号时会把相邻的
# 多字节中文字符误并入变量名导致解析错乱，大括号终止符不受该 bug 影响。
set -u
shopt -s nullglob   # 未命中的通配展开为空而非字面量

CANONICAL="${SKILLS_CANONICAL:-${HOME}/.agents/skills}"

fail=0
fixed=0
created=0
report=""
add() { report="${report}$1\n"; }

normpath() {
  python3 -c "import os,sys; print(os.path.normpath(sys.argv[1]))" "$1" 2>/dev/null || printf '%s\n' "$1"
}
resolve_link() {
  local link="$1" target
  target=$(readlink "${link}") || return 1
  case "${target}" in
    /*) printf '%s\n' "${target}" ;;
    *)  ( cd "$(dirname "${link}")" 2>/dev/null && printf '%s/%s\n' "${PWD}" "${target}" ) ;;
  esac
}

usage() {
  echo "用法: bash skills-repair.sh <skill名|--all> [目标harness目录...]" >&2
  exit 2
}

[ $# -ge 1 ] || usage
TARGET_SKILL="$1"; shift || true

# ---- 校验 skill 参数，防越界（评审 B4-4 教训） ----
skills_to_fix=""
case "${TARGET_SKILL}" in
  --all)
    for e in "${CANONICAL}"/*; do
      [ -e "${e}" ] || [ -L "${e}" ] || continue
      skills_to_fix="${skills_to_fix} $(basename "${e}")"
    done
    [ -n "${skills_to_fix}" ] || { echo "canonical 为空，无事可做"; exit 0; }
    ;;
  ""|.|..|*/*|*[!A-Za-z0-9._-]*)
    # 空名、点、斜杠或白名单字符集之外的直接拒绝（杜绝路径穿越与怪异名）
    echo "非法 skill 名（只允许字母数字._-，且不能是 . 或 ..）: '${TARGET_SKILL}'" >&2; exit 2
    ;;
  *)
    [ -e "${CANONICAL}/${TARGET_SKILL}" ] || [ -L "${CANONICAL}/${TARGET_SKILL}" ] || {
      echo "canonical 中不存在: ${CANONICAL}/${TARGET_SKILL}" >&2; exit 1; }
    skills_to_fix=" ${TARGET_SKILL}"
    ;;
esac

# ---- 过滤不完整实体：无 SKILL.md 的实体不补链（补链等于把残缺传播到所有 harness） ----
checked=""
for s in ${skills_to_fix}; do
  if [ -f "${CANONICAL}/${s}/SKILL.md" ]; then
    checked="${checked} ${s}"
  else
    add "  [跳过] canonical 实体 ${s} 无 SKILL.md（不完整实体或源已失效）——不补链，先跑 doctor 确认"
  fi
done
skills_to_fix="${checked}"
[ -n "${skills_to_fix}" ] || { printf '%b' "${report}"; echo "没有可修的完整实体，无事可做"; exit 0; }

# ---- 目标目录集合 ----
dirs=""
if [ $# -ge 1 ]; then
  for d in "$@"; do
    [ -d "${d}" ] || { echo "目标目录不存在，跳过: ${d}" >&2; continue; }
    dirs="${dirs} ${d}"
  done
else
  cn=$(normpath "${CANONICAL}")
  for d in "${HOME}"/*/skills "${HOME}"/.*/skills "${HOME}"/*/*/skills "${HOME}"/.*/*/skills; do
    [ -d "${d}" ] || continue
    case "${d}" in
      "${CANONICAL}"|"${HOME}/.agents/skills") continue ;;
    esac
    # 跳过整个目录是软链的形态（目录级软链场景无需 per-skill 链）
    [ -L "${d}" ] && continue
    # 已同步证据门槛：自动发现只覆盖"目录里已有至少一条指向 canonical 的链"的 harness。
    # 没有这条门槛，任何碰巧叫 skills 的目录（项目仓库、配置目录）都会被灌满软链——
    # 用户自己的 skills 仓库 ~/Desktop/skills 就会中招。新 harness 首次接入请显式传目录参数。
    synced=0
    for e in "${d}"/* "${d}"/.[!.]*; do
      [ -L "${e}" ] || continue
      t=$(resolve_link "${e}"); t=$(normpath "${t}")
      case "${t}" in
        "${cn}"/*) synced=1; break ;;
      esac
    done
    [ "${synced}" -eq 1 ] || continue
    case " ${dirs} " in
      *" ${d} "*) ;;
      *) dirs="${dirs} ${d}" ;;
    esac
  done
fi
[ -n "${dirs}" ] || { echo "未发现任何目标 harness 目录。用参数显式指定：bash skills-repair.sh ${TARGET_SKILL} <目录>"; exit 1; }

# ---- 逐目录逐 skill 修复 ----
cn=$(normpath "${CANONICAL}")
for dir in ${dirs}; do
  dn=$(normpath "${dir}")
  case "${dn}" in
    "${cn}") continue ;;  # 不碰 canonical 自己
  esac
  for skill in ${skills_to_fix}; do
    entity="${CANONICAL}/${skill}"
    link="${dir}/${skill}"
    [ -e "${entity}" ] || [ -L "${entity}" ] || continue

    if [ -L "${link}" ]; then
      tgt=$(resolve_link "${link}"); tgt=$(normpath "${tgt}")
      if [ -e "${link}" ] && [ "${tgt}" = "$(normpath "${entity}")" ]; then
        continue  # 健康链，幂等跳过
      fi
      case "${tgt}" in
        "${cn}"/*) ;;   # 指向 canonical 内部（错目标/死链）——属于白名单，下方重建
        *)
          # 红线：canonical 之外的链（无论死活）一概不碰——归属不明，第三方内容。
          # 这是现实环境的常见形态（harness 自管链），只提示不计失败——否则退出码失去信号意义
          add "  [跳过] ${link} -> ${tgt} 是 canonical 之外的链，归属不明，不动。请人工确认"
          continue ;;
      esac
      # canonical 内部的死链或错链：白名单动作——unlink 后重建（只对软链，绝不动实体）
      unlink "${link}" 2>/dev/null || { add "  [失败] 无法 unlink ${link}"; fail=1; continue; }
      ln -s "${entity}" "${link}" || { add "  [失败] 建链失败 ${link}"; fail=1; continue; }
      add "  [重建] ${link} -> ${entity}（原死链/错链已移除）"
      fixed=$((fixed+1))
      continue
    fi

    if [ -e "${link}" ]; then
      # 同名实体存在：红线，拒绝覆盖，报告并计失败（评审 B3/B4 核心教训）
      add "  [冲突] ${link} 是实体目录/文件，与 canonical 同名——拒绝覆盖。请人工决定：保留实体（它不受统一层管）还是备份后移除再补链"
      fail=1
      continue
    fi

    # 不存在：建链（绝对路径——吸取相对路径深度事故教训）
    ln -s "${entity}" "${link}" || { add "  [失败] 建链失败 ${link}"; fail=1; continue; }
    add "  [新建] ${link} -> ${entity}"
    created=$((created+1))
  done
done

# ---- 事后验证（评审 B4 教训：建完必须验） ----
for dir in ${dirs}; do
  for skill in ${skills_to_fix}; do
    link="${dir}/${skill}"
    [ -L "${link}" ] || continue
    [ -e "${link}" ] || { add "  [验证失败] ${link} 建链后仍不可达"; fail=1; }
  done
done

add ""
if [ "${fail}" -ne 0 ]; then
  add "完成：新建 ${created} 条，重建 ${fixed} 条，有需要人工处理的冲突（见上）"
else
  add "完成：新建 ${created} 条，重建 ${fixed} 条，无冲突"
fi
printf '%b' "${report}"
[ "${fail}" -eq 0 ]
