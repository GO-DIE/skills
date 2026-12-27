---
name: skill-manager
description: Management standard for agent skills on this machine — directory-style skills have exactly one entity in ~/.agents/skills and are installed/upgraded/removed through the skills CLI with relative symlinks into harness skill directories; anything with extra machinery (plugins, vendor installers, runtime-bundled, syncers) is left to its own official mechanism. Use whenever installing, upgrading, or removing agent skills.
---

# skill-manager：skill 统一管理规范（v3 薄版）

设计原则一句话：**能统一的做到极致简单，不能统一的划出边界，不为例外建机制。**

判断口诀：**它有官方管家就交给官方管家，没有就按目录式统一管。**

## 主线：目录式 skill（占绝大多数）

目录式 skill = 一个含 SKILL.md 的被动文件夹，没有任何机关。这类不需要"管理系统"：

1. **统一落点**：实体只放 `~/.agents/skills/<name>/`，全机只此一份。
   卸载时**先**在各 harness 目录摘掉指向它的软链，**再**删这一个目录
   （顺序不能反：先摘链任何中断点都是干净的；先删实体会留一地死链）。
2. **安装**：有 git 仓库来源的一律 `npx skills add <owner/repo> -g --symlink`。
   skills CLI 天生就是"实体进 canonical + 各 harness 目录放软链"的形态。
   两条纪律：① 必须显式 `--symlink`（否则单 agent 模式下 CLI 会走 copy，
   产生第二份实体）；② 装完瞄一眼实体是不是真在 canonical。
3. **补链是安装动作的一步**：harness 要么原生读 `~/.agents/skills`
   （codex、dsh 等），要么靠软链。每次装完顺手补一次链（三十秒，别省成
   "以后发现再补"——ponytail 系曾因此在 Claude 里隐身数月无人发现）。
   用这段幂等护栏脚本，别徒手敲 `ln -s`（自指、建进目录内部都是实测事故）：

   ```bash
   # 用法: bash 补链.sh <skill名>  —— 幂等，跑多少次都一样
   name="$1"; entity="$HOME/.agents/skills/$name"
   [ -d "$entity" ] || { echo "实体不存在: $entity"; exit 1; }
   for dir in "$HOME"/.claude/skills; do   # 要覆盖更多 harness 就往这行加目录
     [ -d "$dir" ] || continue
     link="$dir/$name"
     if [ -L "$link" ]; then continue; fi          # 已有链则跳过(幂等)
     if [ -e "$link" ]; then echo "冲突: $link 已存在实体, 人工处理"; continue; fi
     ( cd "$dir" && ln -s "../../.agents/skills/$name" "$name" )
   done
   ```

   脚本护栏：只在目标目录已存在时操作、不创建新目录、遇实体冲突停下报告。
   多补无害（读到的都是同一份内容），原生读 canonical 的不补。
4. **升级卸载**：`skills update` / `skills remove`（CLI 装的）；
   本地无来源的直接改文件/删目录。harness 行为知识由 CLI 注册表在上游维护，
   本地不建任何表——harness 变了，最多表现为某个 harness 里 skill 不见了，
   到时查一眼补条链，三十秒的事，不值得为它维护任何数据。
5. **安全底线**：永不用 `rm -rf` 碰软链——macOS 上 `rm -rf <软链>/` 会穿透
   删掉实体内容。删链只准 `rm <路径>`（不带 -r、不带尾斜杠），先确认是链。

## 例外：有额外操作的，按官方机制处置

例外 = 会写 skill 目录之外的文件、要注入 hooks、自带安装器、捆在别的产品里。
**判断方法**：官方让你跑安装命令、装插件、或干目录之外的任何事，就是例外。
处置三条纪律：

1. **不拆不搬**：别为了"统一"把插件拆成文件塞进 canonical——拆出来是
   不会自动触发的残版。实体在哪随官方：能在 canonical 挂引用（软链）就挂，
   挂不了拉倒。
2. **装前知情**：装之前读一遍官方安装说明。它要求写全局文件/注册 MCP/
   跑安装器，就把代价如实告诉用户，用户点头才装。**唯一动作级兜底**：
   若它会往用户自己写的配置文件里塞内容（如 ponytail 的插件形态），
   装前把该配置文件复制一份留作对照——因为只有这种情况，事后无法从
   磁盘区分"哪些是它塞的、哪些是用户自己写的"。
3. **装卸找回官方方式**：升级/卸载一律查官方文档按官方方式做；
   官方没有卸载方式的，读它的安装说明反着做一遍手动清干净。
   **不记任何流水账**——安装说明本身就是卸载说明书。

已识别例外注意事项（现状备忘，非义务清单）：

- **ponytail 系**：目录形态本身干净无注入；塞提示词的是它的插件装法
  （`/plugin install`）。目录式装就按第一类对待。
- **superpowers 类**：是插件不是纯 skill（hooks + 会话注入）。走官方插件
  机制装卸；卸载后瞄一眼插件缓存，旧版本目录可能要手动清。
- **browser-skill**：bsk 安装器装的，实体旁有 `.bsk-source` 哈希账——
  **别手改它的文件**。bsk 没有卸载命令，卸载是手工多步（停 daemon、删实体、
  清链、如有 MCP 配置改动需回滚）。
- **ego-browser**：实体捆在 App 包内，canonical 里的外链软链是正确形态，不动。
- **hermes / cc-switch**：harness 自管体系与第三方同步器，划界不碰。
  cc-switch 的同步行为未验证，看到莫名多出的文件先怀疑它。

## 纪念碑（防重犯的事实，七条）

1. `rm -rf` 带尾斜杠会穿透软链删除实体。
2. skills CLI 不显式 `--symlink` 时可能走 copy——必须显式 `-g --symlink`。
3. "软链遮蔽导致改了不生效"是已证伪的错误理论（同一实体内容永远一致），
   真正有害的只有**实体副本**。
4. 不向 harness 自管体系（hermes 策展、codex `.system`、插件缓存内部）写任何东西。
5. 不给原生读 canonical 的 harness（codex、dsh）补链——无用；但补了也无害，
   别把已有链当成必须清除的污染。
6. 本规范不管插件市场生态（Claude plugins 等）——插件管理器自己管。
7. 本规范自身的红线：**不再引入任何需要保鲜的本地数据**。发现自己在设计
   "缓存""账本""定期校验""漂移检测"时，停下来。

## 明确不做的事

- 不维护任何本地 harness 行为表/账本（会腐烂，上游 CLI 注册表已在做）；
- 不做全机盘点/审计体系（`ls ~/.agents/skills` 临时看一眼就是盘点）；
- 不做跨机器同步、不管项目级 skill（随仓库走）；
- 不为还没出现的例外预先设计——出现了按"例外"一节三步走。
