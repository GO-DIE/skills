#!/bin/bash
# skills-doctor.sh —— 只读体检：照出 CLI 看不见的五类真相
# 不落盘、无缓存、无账本、不写任何文件。退出码恒为 0（它是报告工具不是门禁）。
# 用法: bash skills-doctor.sh [额外harness目录...]
#   无参数时扫描: canonical + 自动发现的 harness skills 目录（$HOME 下一/二层名为 skills 的目录）
#   给参数时追加扫描指定目录（用于注册表外/自定义 harness）
# 兼容性注意：变量展开一律写成 ${var}——bash 3.2（macOS 自带）在无大括号时会把相邻的
# 多字节中文字符误并入变量名导致解析错乱，大括号终止符不受该 bug 影响。
set -u
shopt -s nullglob   # 未命中的通配展开为空而非字面量

CANONICAL="${SKILLS_CANONICAL:-${HOME}/.agents/skills}"
LOCK="${HOME}/.agents/.skill-lock.json"

# ---------- 输出收集 ----------
report=""
add() { report="${report}$1\n"; }

# ---------- 工具函数 ----------
# 解析软链目标的绝对路径（相对链按链所在目录解析，不依赖 realpath 的跨平台差异）
resolve_link() {
  local link="$1" target
  target=$(readlink "${link}") || return 1
  case "${target}" in
    /*) printf '%s\n' "${target}" ;;
    *)  ( cd "$(dirname "${link}")" 2>/dev/null && printf '%s/%s\n' "${PWD}" "${target}" ) ;;
  esac
}
# 规范化路径（去 . / ..），纯文本处理，不要求路径存在
normpath() {
  python3 -c "import os,sys; print(os.path.normpath(sys.argv[1]))" "$1" 2>/dev/null || printf '%s\n' "$1"
}

add "== skills-doctor 体检报告 =="
add "canonical: ${CANONICAL}"
add ""

# ---------- 第一区：canonical 实体健康 ----------
add "-- canonical 区 --"
if [ ! -d "${CANONICAL}" ]; then
  add "  [!] canonical 目录不存在（还没装过任何 skill？）"
else
  ccount=0
  for entry in "${CANONICAL}"/*; do
    [ -e "${entry}" ] || [ -L "${entry}" ] || continue
    name=$(basename "${entry}")
    ccount=$((ccount+1))
    if [ -L "${entry}" ]; then
      tgt=$(resolve_link "${entry}"); tgt=$(normpath "${tgt}")
      if [ ! -e "${entry}" ]; then
        add "  [悬空] ${name} -> $(readlink "${entry}")  (目标不存在：外链源已失效)"
      else
        add "  [外链] ${name} -> ${tgt}  (指向 canonical 之外；属本地活目录模式，源动则全灭)"
      fi
    elif [ -d "${entry}" ]; then
      if [ ! -f "${entry}/SKILL.md" ]; then
        add "  [异常] ${name}  (实体目录但无 SKILL.md——可能是不完整拷贝)"
      fi
      # 手改检测：与锁内 hash 对比（需要 python3 和锁文件）
      if [ -f "${LOCK}" ] && command -v python3 >/dev/null 2>&1; then
        res=$(python3 - "${LOCK}" "${name}" "${entry}" <<'PYEOF' 2>/dev/null
import json, sys, hashlib, os
lockf, name, path = sys.argv[1], sys.argv[2], sys.argv[3]
try:
    lock = json.load(open(lockf))
except Exception:
    sys.exit(0)
skills = lock.get("skills", {})
ent = skills.get(name)
if not ent:
    print("untracked")
    sys.exit(0)
recorded = ent.get("skillFolderHash") or ""
if not recorded:
    sys.exit(0)   # 无记录 hash（well-known 等）跳过
# 复刻 CLI 的目录 hash：排除 .git/__pycache__/__pypackages__/metadata.json，
# 按相对路径排序，路径+内容入 sha256（近似实现——算法细节可能与 CLI 有出入，
# 因此不一致只作"值得人工 diff 看一眼"的提示，不作定论）
EXC_DIRS={".git","__pycache__","__pypackages__"}; EXC_FILES={"metadata.json"}
items=[]
for root,dirs,files in os.walk(path):
    dirs[:] = sorted(d for d in dirs if d not in EXC_DIRS)
    for f in sorted(files):
        if f in EXC_FILES: continue
        full=os.path.join(root,f)
        rel=os.path.relpath(full,path)
        items.append(rel)
items.sort()
h=hashlib.sha256()
for rel in items:
    h.update(rel.encode()); h.update(b"\0")
    try:
        h.update(open(os.path.join(path,rel),"rb").read())
    except Exception: pass
    h.update(b"\0")
mine=h.hexdigest()
print("match" if mine==recorded else "diff")
PYEOF
)
        case "${res}" in
          untracked) add "  [未跟踪] ${name}  (canonical 里存在但锁中无记录——手工放的/外链的/别的工具装的；skills update 管不到它)" ;;
          diff)      add "  [手改?] ${name}  (内容 hash 与锁记录不一致——若上游更新，这些改动会被静默覆盖。注意：hash 算法为近似复刻，请人工 diff 确认)" ;;
        esac
      fi
    fi
  done
  [ "${ccount}" -eq 0 ] && add "  (canonical 为空)"
fi
add ""

# ---------- 第二区：harness 目录扫描 ----------
# 发现候选 harness 目录：$HOME 下一层/二层所有名为 skills 的目录
# 注意：harness 目录几乎全是点开头（.claude/.codex/...），通配必须显式含 .*
candidates=""
for d in "${HOME}"/*/skills "${HOME}"/.*/skills "${HOME}"/*/*/skills "${HOME}"/.*/*/skills; do
  [ -d "${d}" ] || [ -L "${d}" ] || continue
  case "${d}" in
    "${CANONICAL}"|"${HOME}/.agents/skills") continue ;;  # canonical 已扫
  esac
  case " ${candidates} " in
    *" ${d} "*) ;;                         # 去重（一层/二层模式可能重复命中）
    *) candidates="${candidates} ${d}" ;;
  esac
done
# 追加用户显式声明的目录
for d in "$@"; do
  case " ${candidates} " in
    *" ${d} "*) ;;
    *) candidates="${candidates} ${d}" ;;
  esac
done

cn=$(normpath "${CANONICAL}")
for dir in ${candidates}; do
  # canonical 之外的 skills 目录
  if [ -L "${dir}" ]; then
    tgt=$(resolve_link "${dir}"); tgt=$(normpath "${tgt}")
    if [ "${tgt}" = "${cn}" ]; then
      add "-- ${dir} --"
      add "  [目录级软链] 整个目录 -> canonical（受限候选形态；本目录内容即 canonical 内容，上方 canonical 区已覆盖）"
      add ""
      continue
    else
      add "-- ${dir} --"
      add "  [外链目录] 整个目录是指向 ${tgt} 的软链（非 canonical——异常形态，请人工确认）"
      add ""
      continue
    fi
  fi
  add "-- ${dir} --"
  found=0
  for entry in "${dir}"/* "${dir}"/.[!.]*; do
    [ -e "${entry}" ] || [ -L "${entry}" ] || continue
    name=$(basename "${entry}")
    found=$((found+1))
    if [ -L "${entry}" ]; then
      tgt=$(resolve_link "${entry}"); tgt=$(normpath "${tgt}")
      case "${tgt}" in
        "${cn}"/*)
          if [ -e "${entry}" ]; then
            :  # 健康链，不报告（报告只列异常，健康情况由统计给出）
          else
            add "  [死链] ${name} -> $(readlink "${entry}")  (指向 canonical 内不存在的目标——实体已被删或移走)"
          fi ;;
        *)
          if [ -e "${entry}" ]; then
            add "  [外链] ${name} -> ${tgt}  (指向 canonical 之外——不受统一层管理，请确认归属)"
          else
            add "  [死链] ${name} -> $(readlink "${entry}")  (悬空外链)"
          fi ;;
      esac
    elif [ -d "${entry}" ]; then
      if [ -f "${CANONICAL}/${name}/SKILL.md" ] || [ -L "${CANONICAL}/${name}" ]; then
        add "  [实体副本] ${name}  (harness 目录里的实体目录，与 canonical 同名——违反单一实体纪律；内容可能已漂移)"
      elif [ "${name#.}" != "${name}" ]; then
        add "  [harness自产] ${name}  (点开头目录，推测为 harness 自建/系统内容——只展示，不要动)"
      else
        add "  [独立实体] ${name}  (实体目录且 canonical 无同名——本地手装/工具自装/harness 自产；不归统一层管，确认来源前别动)"
      fi
    fi
  done
  [ "${found}" -eq 0 ] && add "  (空目录)"
  add ""
done

# ---------- 汇总 ----------
add "-- 说明 --"
add "本报告只读、实时计算、不落盘。'手改?'的 hash 为近似复刻，命中时请人工 diff 确认。"
add "harness自产/独立实体/第三方目录一律只展示——确认归属前不要删。"
add "repair 的自动发现只覆盖'已有指向 canonical 的链'的 harness 目录；新 harness 首次接入请把目录作为参数显式传给 repair。"
printf '%b' "${report}"
