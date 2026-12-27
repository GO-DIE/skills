---
name: skill-manager
description: Install, upgrade and uninstall agent skills on this machine without making a mess. One entity per skill in ~/.agents/skills, skills CLI for installs, symlinks for harnesses that need them, official mechanisms for anything that is not a plain directory. Use whenever installing, upgrading or removing agent skills.
---

# skill-manager:skill 安装管理纪律

skill 分两类,先分类再动手:

- **纯目录式**:只是一堆文件——以 SKILL.md 为入口,可带 scripts/references/assets 等附件目录(这是常态不是机关)。安装方式就是"把文件夹放好":没有安装器、没有 hook、不写目录之外。占大多数,走下文的五条纪律。**判据是"只是一堆文件",不是"有没有 SKILL.md"**——插件包里也含一堆 SKILL.md,单靠这个文件分辨不出来。
- **有额外操作/官方管家类**:带安装器、是插件、或会往 skill 目录之外写东西。走"例外处置"一节,别套主线。

## 主线五条纪律(纯目录式)

1. **统一落点**:实体只放 `~/.agents/skills/<name>/`,全机只此一份。任何 harness 目录里出现的只能是软链,不能是第二份实体。
2. **安装用 CLI**:有 git 仓库来源的一律 `npx skills add <owner/repo> -g --symlink`。必须显式 `--symlink`——单 agent 模式下 CLI 默认走 copy,会产生第二份实体。装完瞄一眼实体是不是真在 `~/.agents/skills/`。
3. **缺链才补链**:CLI 安装时会自动给**检测到的** harness 建链——这是正常路径,不用管。需要手工补的只有三种情况:① 装完发现某个 harness 里没有(安装时没检测到它,比如 npx 环境、或 harness 是后装的);② 非 CLI 来源的 skill;③ 历史遗留缺链。检查方法:看一眼该 harness 的 skills 目录里有没有这个名字,十秒钟。补链时别徒手敲 `ln -s`(自指、建进目录内部都是实测事故),用这段幂等护栏脚本:

```bash
# 用法: bash 补链.sh <skill名>  —— 幂等,跑多少次都一样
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

   脚本只在目标目录已存在时操作、不创建新目录、遇实体冲突停下来报告——这三个护栏就是它存在的意义。
4. **升级卸载用 CLI**:CLI 装的用 `skills update` / `skills remove`;本地无来源的直接改文件/删目录。卸载顺序:先摘各 harness 目录里的软链,再删实体——顺序不能反,先删实体会留一地死链。
5. **删链安全底线**:永不用 `rm -rf` 碰软链——macOS 上 `rm -rf <软链>/` 会穿透删掉实体内容。删链只准 `rm <路径>`(不带 -r、不带尾斜杠),先确认它确实是链。

不维护任何 harness 行为表:哪家读不读 canonical,现场看一眼就知道;harness 变了最多表现为某个 skill 不见了,补条链三十秒,不值得为它维护数据。

## 例外处置(有额外操作/官方管家类)

固定三步:① 装之前读一遍它的官方安装说明;② 它要求做 skill 目录之外的事(写全局文件/装插件/跑安装器),如实告诉用户代价是什么,让用户决定;③ 按官方方式装/卸,不拆不搬——别为了"统一"把插件拆成文件塞进 canonical,拆出来的是个不会自动触发的残版。

官方没有卸载方式的,回头读它的安装说明反着做一遍,手动清干净。不为此记任何安装流水账——安装说明本身就是卸载说明书。

**唯一的例外动作**:若装的东西会往全局配置文件(如 `~/.agents/AGENTS.md`)塞内容,装前把该文件复制一份留底,卸载时对照恢复。

### 注意事项(已知例外,死的档案)

- **ponytail 系**:目录形态本身干净。若改用插件形态装,适用上面的例外动作(留底 AGENTS.md)。
- **superpowers 类**:是插件不是纯 skill,内含 hooks + SessionStart 每会话注入。要用就走 harness 官方插件机制装/卸,不归本纪律管。卸载后瞄一眼插件缓存,旧版本目录可能要手动清。
- **browser-skill(bsk)**:实体已在 canonical(合规),但别手改它的文件——改了 bsk 升级会乱。升级走 bsk;bsk 没有卸载命令,卸载是手工活:停 daemon、删实体、清各 harness 的链、若 `--mcp` 改写过 MCP 配置需回滚。
- **ego-browser**:实体捆在 ego App 包内,canonical 里是指向它的外链软链——正确形态,不动,随 App 升级卸载。
- **orca-cli / orchestration**:Orca 产品随附说明书,当系统自带,不碰;升级用 `orca skills update`。
- **hermes**:自带策展体系的独立生态,划界——不往它目录里塞链,不动它内容。
- **cc-switch**:第三方同步器,唯一未验证的主动写入风险——它的 sync 会不会把软链替换成副本未知。不碰它,但看到 harness 目录里莫名多出的文件先怀疑它。

## 纪念碑(防重犯,七条)

1. `rm -rf` 带尾斜杠穿透软链删实体——删链纪律见主线第 5 条。
2. skills CLI 单 agent 安装默认 copy——必须显式 `-g --symlink`。
3. "软链遮蔽导致改了不生效"是已被三次证伪的错误理论——软链指向同一实体,读到永远一致;真正有害的只有实体副本。
4. 不向 harness 自管体系(hermes 策展、codex `.system`、插件缓存内部)写任何东西。
5. 不给原生读 canonical 的 harness 补链——无用;但补了也无害,别把已有链当成必须清除的污染。
6. 插件市场生态(Claude plugins 等)归插件管理器管,本纪律不伸手。
7. 红线:不再引入任何需要保鲜的本地数据。发现自己在设计"缓存""定期校验""漂移检测"时停下来——那些就是被砍掉的过度设计。

## 明确不做的事

- 不维护本地 harness 行为表/账本(会腐烂,上游 CLI 注册表已经干了这活);
- 不做全机盘点/审计体系(`ls ~/.agents/skills` 临时看一眼就是盘点);
- 不做跨机器同步,不管项目级 skill(随仓库走);
- 不为还没出现的例外预先设计——出现了按例外处置三步走。
