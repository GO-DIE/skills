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
      # hash 复刻自 skills CLI v1.13.1 dist 源码（逐字节验证过）：
      #   锁中 64 位 hex = hashSkillFiles 内容 hash（sha256，path\0len\0content，CRLF→LF 规范化，
      #     排除 .git/__pycache__/__pypackages__ 目录与任意层 metadata.json，符号链接仅跟随 canonical 内部目标）
      #   锁中 40 位 hex = 上游 git tree sha1（github 安装的 pin 值；按 git 树格式重算：
      #     模式 100644/100755/120000/40000，目录名带 '/' 参与排序，应用同一套排除规则
      #     ——排除是 doctor 的本意：锁里 pin 的是"上游树"，磁盘上被排除的运行时残留不算手改）
      #   64 位不匹配时回退尝试 legacy 格式（旧版 CLI：排除 .git/node_modules、无分隔符拼接）——
      #     命中即"磁盘未动、只是锁为旧格式"，与手改区分开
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
recorded = (ent.get("skillFolderHash") or "").strip().lower()
if not recorded:
    sys.exit(0)   # 无记录 hash（well-known 等）跳过

EXC_DIRS = {".git", "__pycache__", "__pypackages__"}
EXC_FILES = {"metadata.json"}

def is_excluded(nm, is_dir):
    return nm in EXC_FILES or (is_dir and nm in EXC_DIRS)

def collect_files(root):
    """逐字节复刻 CLI collectSkillFolderFiles：软链只跟随 root 内部目标，
    目录入参即排除，循环祖先防护。"""
    root_real = os.path.realpath(root)
    results = []
    def walk(dirpath, realdir, prefix, ancestors):
        if realdir in ancestors:
            return
        branch = ancestors | {realdir}
        try:
            names = os.listdir(dirpath)
        except OSError:
            return
        for nm in names:
            full = os.path.join(dirpath, nm)
            rel = prefix + nm
            if os.path.islink(full):
                if not os.path.exists(full):
                    continue
                try:
                    target = os.path.realpath(full)
                except OSError:
                    continue
                if target != root_real and not target.startswith(root_real + os.sep):
                    continue
                if any(p.lower() == ".git" for p in os.path.relpath(target, root_real).split(os.sep)):
                    continue
                isdir = os.path.isdir(target)
                if is_excluded(nm, isdir):
                    continue
                child_real = target
            else:
                isdir = os.path.isdir(full)
                if not isdir and not os.path.isfile(full):
                    continue
                if is_excluded(nm, isdir):
                    continue
                child_real = os.path.join(realdir, nm)
            if isdir:
                walk(full, child_real, rel + "/", branch)
            else:
                try:
                    with open(full, "rb") as fh:
                        results.append((rel, fh.read()))
                except OSError:
                    pass
    walk(root, root_real, "", frozenset())
    return results

def normalize_lf(content):
    if b"\x00" in content or b"\r\n" not in content:
        return content
    return content.replace(b"\r\n", b"\n")

def content_hash(files):
    """逐字节复刻 CLI hashSkillFiles：path\0len\0content，字节序排序。"""
    entries = [(p.replace("\\", "/").encode("utf-8"), normalize_lf(c)) for p, c in files]
    entries.sort(key=lambda e: e[0])
    h = hashlib.sha256()
    for pb, content in entries:
        h.update(pb)
        h.update(b"\x00")
        h.update(str(len(content)).encode())
        h.update(b"\x00")
        h.update(content)
    return h.hexdigest()

def legacy_hash(root):
    """旧版 CLI computeLegacySkillFolderHash 复刻：排除 .git/node_modules，
    无分隔符拼接 path+content，sha256。"""
    files = []
    for r, dirs, fs in os.walk(root):
        dirs[:] = [d for d in dirs if d not in (".git", "node_modules")]
        for f in fs:
            full = os.path.join(r, f)
            if os.path.isfile(full) and not os.path.islink(full):
                rel = os.path.relpath(full, root).replace(os.sep, "/")
                try:
                    files.append((rel, open(full, "rb").read()))
                except OSError:
                    pass
    files.sort(key=lambda x: x[0])
    h = hashlib.sha256()
    for rel, content in files:
        h.update(rel.encode("utf-8"))
        h.update(content)
    return h.hexdigest()

def git_tree_hash(p):
    """git tree sha1 复刻（应用 CLI 排除规则——见头部注释）。"""
    ents = []
    try:
        names = os.listdir(p)
    except OSError:
        names = []
    for nm in names:
        full = os.path.join(p, nm)
        islink = os.path.islink(full)
        isdir = os.path.isdir(full) and not islink
        if nm in EXC_FILES or (isdir and nm in EXC_DIRS) or nm == ".git":
            continue
        if islink:
            t = os.readlink(full).encode("utf-8")
            sha = hashlib.sha1(b"blob %d\x00" % len(t) + t).hexdigest()
            ents.append(("120000", nm, sha, False))
        elif isdir:
            ents.append(("40000", nm, git_tree_hash(full), True))
        elif os.path.isfile(full):
            try:
                c = open(full, "rb").read()
            except OSError:
                continue
            sha = hashlib.sha1(b"blob %d\x00" % len(c) + c).hexdigest()
            mode = "100755" if os.stat(full).st_mode & 0o100 else "100644"
            ents.append((mode, nm, sha, False))
    ents.sort(key=lambda e: (e[1] + "/").encode("utf-8") if e[3] else e[1].encode("utf-8"))
    body = b""
    for mode, nm, sha, _ in ents:
        body += mode.encode() + b" " + nm.encode("utf-8") + b"\x00" + bytes.fromhex(sha)
    return hashlib.sha1(b"tree %d\x00" % len(body) + body).hexdigest()

try:
    if len(recorded) == 64:
        files = collect_files(path)
        if content_hash(files) == recorded:
            print("match")
        elif legacy_hash(path) == recorded:
            print("legacy-match")
        else:
            print("diff")
    elif len(recorded) == 40:
        print("match" if git_tree_hash(path) == recorded else "diff")
    else:
        sys.exit(0)   # 无法识别的 hash 格式，跳过
except Exception:
    sys.exit(0)
PYEOF
)
        case "${res}" in
          untracked)     add "  [未跟踪] ${name}  (canonical 里存在但锁中无记录——手工放的/外链的/别的工具装的；skills update 管不到它)" ;;
          diff|legacy-match)
            # python 的 legacy 复刻用字节序排序，而真 legacy 用 ICU collation（localeCompare）——
            # 混合大小写/非 ASCII 文件名时两者排序不同。命中 legacy-match 只是"可能是旧格式"，
            # 须用 node（真实 localeCompare）终裁；node 缺席时保守地报手改并注明。
            fin="${res}"
            if [ "${res}" != "match" ] && command -v node >/dev/null 2>&1; then
              recorded=$(python3 -c "import json,sys;print(((json.load(open(sys.argv[1])).get('skills',{}).get(sys.argv[2]) or {}).get('skillFolderHash') or '').strip().lower())" "${LOCK}" "${name}" 2>/dev/null)
              if [ ${#recorded} -eq 64 ]; then
                legnode=$(node - "${entry}" <<'NODEEOF' 2>/dev/null
// 逐行翻译自 CLI dist computeLegacySkillFolderHash（含 localeCompare 排序与软链跳过语义）
const { createHash } = require('node:crypto');
const { readdirSync, readFileSync } = require('node:fs');
const { join, relative } = require('node:path');
const skillDir = process.argv[2];
const files = [];
const collect = (dir) => {
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const full = join(dir, entry.name);
    if (entry.isDirectory()) {
      if (entry.name === '.git' || entry.name === 'node_modules') continue;
      collect(full);
    } else if (entry.isFile()) {
      files.push({ relativePath: relative(skillDir, full).split('\\').join('/'), content: readFileSync(full) });
    }
  }
};
try {
  collect(skillDir);
  files.sort((a, b) => a.relativePath.localeCompare(b.relativePath));
  const hash = createHash('sha256');
  for (const f of files) { hash.update(f.relativePath); hash.update(f.content); }
  console.log(hash.digest('hex'));
} catch {}
NODEEOF
)
                if [ -n "${legnode}" ] && [ "${legnode}" = "${recorded}" ]; then
                  fin="legacy-match-node"
                fi
              fi
            fi
            case "${fin}" in
              legacy-match-node) add "  [锁格式陈旧] ${name}  (内容与锁一致但为旧版 CLI hash 格式（node/localeCompare 终裁）——磁盘未动；跑 skills update 可刷新锁格式)" ;;
              legacy-match)      add "  [手改?] ${name}  (内容 hash 与锁记录不一致；字节序近似匹配旧格式但未经 node 终裁——多半是旧格式锁的干净副本，人工 diff 确认)" ;;
              *)                 add "  [手改?] ${name}  (内容 hash 与锁记录不一致（CLI 算法逐字节复刻）——若上游更新，这些改动会被静默覆盖。请人工 diff 确认)" ;;
            esac ;;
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
        # 上游开发仓库识别：实体目录若位于 git 仓库内，且该仓库 remote 与锁中记录的上游
        # 来源一致（owner/repo slug 或 URL，大小写不敏感），则它是该 skill 的开发仓库
        # 工作副本——信息的，不是违规副本（本工具自己的仓库就会被扫进来）。
        upstream=""
        if command -v git >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 && [ -f "${LOCK}" ]; then
          upstream=$(python3 - "${LOCK}" "${name}" "${entry}" <<'PYEOF' 2>/dev/null
import json, re, subprocess, sys
lockf, name, path = sys.argv[1], sys.argv[2], sys.argv[3]
try:
    ent = json.load(open(lockf)).get("skills", {}).get(name)
except Exception:
    sys.exit(0)
if not ent:
    sys.exit(0)
def run(args):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=5).stdout.strip()
    except Exception:
        return ""
top = run(["git", "-C", path, "rev-parse", "--show-toplevel"])
if not top:
    sys.exit(0)
url = run(["git", "-C", path, "remote", "get-url", "origin"]) or run(["git", "-C", path, "config", "--get", "remote.origin.url"])
if not url:
    sys.exit(0)
def slug(u):
    m = re.search(r"[:/]([^/:]+/[^/]+?)(?:\.git)?/?$", u.strip())
    return m.group(1).lower() if m else u.strip().lower()
src = (ent.get("source") or "").lower()
surl = (ent.get("sourceUrl") or "").lower()
if slug(url) == slug(src) or slug(url) == slug(surl) or url.rstrip("/") == surl.rstrip("/"):
    print(top)
PYEOF
)
        fi
        if [ -n "${upstream}" ]; then
          add "  [上游仓库] ${name}  (位于 git 仓库 ${upstream} 的工作副本，remote 与锁中上游一致——开发副本属正常形态；注意它不走 canonical 分发，与安装版可能版本不同)"
        else
          add "  [实体副本] ${name}  (harness 目录里的实体目录，与 canonical 同名——违反单一实体纪律；内容可能已漂移)"
        fi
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
add "本报告只读、实时计算、不落盘。'手改?'的 hash 为 CLI v1.13.1 算法逐字节复刻（64位=内容hash，40位=git tree sha1，旧格式锁自动识别），命中时仍建议人工 diff 确认后再动。"
add "harness自产/独立实体/第三方目录一律只展示——确认归属前不要删。"
add "repair 的自动发现只覆盖'已有指向 canonical 的链'的 harness 目录；新 harness 首次接入请把目录作为参数显式传给 repair。"
printf '%b' "${report}"
