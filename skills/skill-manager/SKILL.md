---
name: skill-manager
description: Install, upgrade and uninstall agent skills on this machine without making a mess. One entity per skill in ~/.agents/skills, skills CLI for installs, symlinks for harnesses that need them, official mechanisms for anything that is not a plain directory. Use whenever installing, upgrading or removing agent skills.
---

# skill-manager:skill 安装管理纪律

skill 分两类,先分类再动手:

- **纯目录式**:只是一堆文件——以 SKILL.md 为入口,可带 scripts/references/assets 等附件目录(这是常态不是机关)。安装方式就是"把文件夹放好":没有安装器、没有 hook、不写目录之外。占大多数,走下文的纪律。**判据是"只是一堆文件",不是"有没有 SKILL.md"**——插件包里也含一堆 SKILL.md,单靠这个文件分辨不出来。
- **有额外操作/官方管家类**:带安装器、是插件、或会往 skill 目录之外写东西。走"例外处置"一节,别套主线。

## 机器底座(一次性配置,全局生效)

```bash
npx -y skills config set -g scope global    # 裸命令锚定全局,不再污染项目目录
npx -y skills config set -g mode symlink    # 全局默认软链安装,不产生第二份实体
```

这两行落盘在 `~/.config/skills/config.yaml`,是本纪律成立的前提。换了机器第一件事就是把它们配上。注意:`config set` 不带 `-g` 会写进当前项目的本地配置——每次都必须带。

## 主线纪律(纯目录式)

1. **统一落点**:实体只放 `~/.agents/skills/<name>/`(下称 canonical),全机只此一份。任何 harness 目录里出现的只能是软链,不能是第二份实体。
2. **安装用 CLI**:有 git 仓库来源的一律 `npx skills add <owner/repo> -g`。配好底座后 mode 默认 symlink,不显式 `--symlink` 也行;但装上瘾前第一次还是显式写上,顺便验证配置生效了。装完瞄一眼实体是不是真在 canonical。CLI 安装只给**安装时检测到的** harness 建链——注册表外的 harness 不会有链,这是预期行为不是故障。本地路径来源(非 git)装完不会自动更新,要更新就重跑一次 add。
3. **体检用 doctor,补链用 repair**——别徒手敲 `ln -s`(自指、建进目录内部、相对路径深度错,全是实测事故)。下面的 `scripts/` 路径相对于本 SKILL.md 所在目录,执行时用解析出的绝对路径:

```bash
bash <本skill目录>/scripts/skills-doctor.sh            # 只读体检:死链/外链/实体副本/未跟踪/手改痕迹
bash <本skill目录>/scripts/skills-repair.sh --all      # 幂等补链修链:缺链建链,错链重建
bash <本skill目录>/scripts/skills-repair.sh <名字>     # 只修单个 skill
bash <本skill目录>/scripts/skills-repair.sh --all <目录>  # 显式接入新 harness(首次必须显式)
```

   - doctor 只读、退出码恒 0。repair 是白名单机械操作:**只碰软链**;遇到同名实体目录拒绝覆盖、报告并退出码 1,由人决定备份还是保留;canonical 之外的链、点开头目录、独立实体一律不碰。
   - repair 自动发现只覆盖"已有指向 canonical 的链"的 harness 目录——没这条门槛,任何碰巧叫 skills 的目录(比如用户自己的 skills 仓库)都会被灌满软链。新 harness 首次接入显式传目录。
   - doctor 的"手改?"逐字节复刻 CLI v1.13.1 的 hash(64 位锁=内容 hash,40 位锁=git tree sha1;旧版 CLI 格式的锁识别为"锁格式陈旧"单独报告,不算手改),命中可信度已足够,但仍建议人工 diff 确认后再动。开发仓库工作副本会被识别为"上游仓库"信息项,不再误报实体副本。

4. **升级卸载用 CLI**:CLI 装的用 `skills update` / `skills remove`——remove 会顺带清掉它建过的链,不要先手工摘链再 remove(顺序反了没事,但多此一举)。**升级前如果改过他实体里的文件,先用 doctor 看"手改?"**——上游更新时本地改动会被静默覆盖,CLI 不提醒。本地改动的正路:fork 上游或备份后重打补丁。
5. **删链安全底线**:永不用 `rm -rf` 碰软链——macOS 上 `rm -rf <软链>/` 会穿透删掉实体内容(实测)。删链用 `unlink <路径>`(它拒绝目录、拒绝尾斜杠,天然保险),或者 `rm <路径>`(不带 -r、不带尾斜杠)。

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
- **`agents.exclude` 配置陷阱**:被 exclude 的 harness 不仅不再被建链,`remove` 时也不会清理它目录里的旧链——exclude 之前先清理干净。
- **深层 harness 目录**(如藏在 `~/Library` 三层以下的)不在 doctor/repair 自动发现的两层通配范围内,需要时用参数显式传给脚本。

## 纪念碑(防重犯)

1. `rm -rf` 带尾斜杠穿透软链删实体——删链纪律见主线第 5 条。
2. skills CLI 单 agent 安装默认 copy、裸命令污染项目目录——底座两行配置就是为此存在。
3. "软链遮蔽导致改了不生效"是已被三次证伪的错误理论——软链指向同一实体,读到永远一致;真正有害的只有实体副本。
4. 不向 harness 自管体系(hermes 策展、codex `.system`、插件缓存内部)写任何东西。
5. 不给原生读 canonical 的 harness 补链——无用;但补了也无害,别把已有链当成必须清除的污染。
6. 插件市场生态(Claude plugins 等)归插件管理器管,本纪律不伸手。
7. 红线:不再引入任何需要保鲜的本地数据。发现自己在设计"缓存""定期校验""漂移检测"时停下来——那些就是被砍掉的过度设计。
8. 写操作脚本的三条铁律(全是实测):变量展开永远 `${var}`(bash 3.2 会把相邻中文字符并入变量名);删链用 `unlink` 不用 `rm -rf`;通配符必须显式包含 `.*` 才能扫到 dot 开头的 harness 目录。

## 明确不做的事

- 不维护本地 harness 行为表/账本(会腐烂,上游 CLI 注册表已经干了这活);
- 不做全机盘点/审计体系(doctor 跑一遍就是盘点);
- 不做跨机器同步,不管项目级 skill(随仓库走);
- 不为还没出现的例外预先设计——出现了按例外处置三步走。
