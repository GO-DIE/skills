# skill 统一管理规范 v2（重设计稿）

> 状态：三方（Claude / codex / dsh）讨论收敛稿 v1.0，待用户裁决。
> 本文是设计规范全文；`skills/skill-manager/SKILL.md` 的改写将从此文派生。
> 讨论过程与证据：组内十轮辩论 + "Skill 设计评审"会话遗产 + 两份盲评方案
> （`/tmp/skill-proposals/proposal-claude.md` / `proposal-dsh.md`，附录证据包）。

---

## 第一部分 · 已决事项纪念碑

以下问题已被拍死。规范的任何后续修订**不得重新打开**，
除非有新的生态级事实推翻其前提。修订者发现自己在重新辩论这些条目时，
应先停下来重读本节。

| # | 已决问题 | 裁定 | 关键依据 |
|---|---|---|---|
| M1 | "装了哪些 skill"的权威答案 | `skillctl survey` 聚合重建视图，**不是** `ls ~/.agents/skills` | 本机反证：hermes 策展、codex `.system`、Claude 插件缓存中的 skill 永远不进 canonical 但属合法安装 |
| M2 | "一处实体"强形式 | 错误。改为"单一权威实体 + 所有权分层" | ego-browser 实体在 .app bundle 内、插件实体在插件缓存，皆为官方正常形态而非待归置的混乱 |
| M3 | per-harness 定向安装 | **不支持，禁止重开**。默认全机生效；"从某 harness 摘除入口"降格为手动维护命令 | 用户原话："放 ~/.agents/skills 的话所有支持的都会生效，这个是允许的……是不是就不需要支持指定安装给哪个 harness 了" |
| M4 | 遮蔽机制 | **软链遮蔽不可能导致内容过期**（解析后同一 inode）。"软链遮蔽致改了不生效"系误认，**曾在讨论中三次复活（提出→反驳→再采纳→歼灭），禁止第四次复活**。给原生扫描 harness 的软链该摘的真实理由是：冗余 + audit 噪音 + 干涉面。残余真实风险只有三：①同名实体副本遮蔽 canonical（收敛问题，audit 管辖）②canonical 整目录替换时 watcher 丢事件（热重载降级，与软链无关）③冗余链扩大被外部写者改写的表面积 | 三方三轮辩论清算；错误机制会诱导未来执行者把无害引用当缺陷修复 |
| M5 | 零固化知识语义 | 规范**文本**零知识；知识合法存在于：上游持续刷新的注册表、带证据时效的 catalog 缓存、机器状态（用户意图/授权）。宣称"零知识一律照发"本身含隐性假设，不是零知识 | cc-switch 实锤：枚举目录 ≠ harness 目录 |
| M6 | `.skill-lock.json` | 只读镜像、绝不双写。其 key 为显示名非目录名、有空 hash 腐烂条目、格式为 CLI 内部实现细节 | 全场 unanimous + 实证 |
| M7 | 原生扫 canonical 的 harness | **不补链**，理由是"零收益 + 干涉面"（非遮蔽风险）。品牌目录中指向已可见 skill 的历史冗余链，迁移阶段经用户确认后摘除 | 注册表机械规则 + dsh 第一人称实证 |
| M8 | skills CLI 行为 | "用了 CLI 就等于单实体"为假：单 agent 安装时 `defaultInstallMode` 走 copy。主干调用必须显式 `-g --symlink -y`，装后必验证落盘形态 | 评审沙箱实测 |
| M9 | LLM 与 shell | 文件增删改一律过工具；LLM 永不现场拼 `rm`/`ln`。尾斜杠穿透删实体、`ln -s` 非幂等、canonical 自指链接全为实锤事故 | 三方独立收敛 |
| M10 | 软链路径风格 | 统一**相对路径**（与 skills CLI 一致，家目录迁移不死链）。本机相对/绝对混用为既成不一致事实 | 本机勘察 |
| M11 | 注入层归属 | 激活**机制**出规（不代做、不发明格式）；生效**程度登记**入规。快照 diff 管"注入了什么、怎么还原"（事后审计），生效登记管"怎样算生效、当前到什么程度"（事前告知），两翼缺一不可 | dsh/Claude 合流 + codex 快照 diff 提议 |
| M12 | 外部写者 | 只观察、标注、告警、对账，**不阻止**。用户自装的同步工具（cc-switch `skillSyncMethod: auto`）是其主权 | 越权阻止用户工具是规范的手伸错地方 |
| M13 | 冲突仲裁前置纪律 | 判冲突前先审证据证明力："厂商邻近工具写了某目录"或"实机存在某链接"均不构成"harness 读取行为"的证据，表面冲突 ≠ 真冲突。**"厂商安装器声明 = 一手证据"系误认**：bsk 类安装器内嵌的是自家路径表，与 CLI 注册表同为第三方聚合，**平级、无优先级、只能交叉验证**；一手证据仅指 harness 自家文档/配置 schema/实测加载行为。另戒：产品名相似不等于同一产品（kimi-code vs kimi-code-cli） | kimi-code 案例三次误引后的教训 |
| M14 | 安装只增不改 | 历史残留（旧软链、旧副本、异源链接）安装时一律不删不搬不覆盖，仅报告；清理必须用户明示触发 | 评审用户原话："在安装的时候不要调整老的逻辑，除非用户指定要调整……不要乱删" |
| M15 | 三通道遗产 | skills CLI 通道 / 厂商安装器通道（开放类别）/ 本地无来源通道——v2 的通道分工是其精确化，不是推翻 | 评审收敛成果 |
| M16 | 文本唯一性 | **已收敛文本优先于新起草**——修订永远以 patch 作用于既有 canonical 文本，禁止另起炉灶写平行版本（本讨论收官阶段险些产出第四份平行草稿，为实录）。配套：结论正确但机制错误的论据必须连根拔除，不得留半截 | codex 提议；收官教训实录 |

---

## 第二部分 · 规范正文

### 2.1 三条不变量

1. **单一权威实体**：本规范管理的目录式 skill，用户级实体有且仅有一份，位于
   `~/.agents/skills/<name>/`。任何 harness 目录中不得存在同一 skill 的第二份内容副本；
   允许形态只有指向 canonical 的相对路径软链，或不存在。例外按所有权分层（§4）登记，
   不构成违规。
2. **分发即引用**：分发决策按 §2.3 执行；凡分发，只建软链，不复制实体。
3. **生效显式化**：每个 skill 的每次安装，收尾必须按 §2.5 模板如实报告生效程度。
   "装了但没生效"不允许静默发生。

### 2.2 通道路由

> **`-y` 语义实证**（skills CLI v1.12.2 源码级取证，取代评审时期的 `-a` 显式指定方案）：
> `-y` 模式下 CLI 自动选择**检测到的已安装 harness** + universal 组（共享 canonical，
> 无扩散成本）；`lastSelectedAgents` 仅用于交互模式下的预选高亮，**不参与 `-y` 的
> 目标解析**——评审时期担心的"按漂移的历史清单分发"不存在。注意两条边界：
> ① 零检测结果 + `-y` → 目标为全部 allowed agents（噪音但无害：非 explicit 不创建
> 缺失目录）；② 显式 `-a` 会**创建不存在的 harness 目录**（`createMissingAgentRoot`
> 对 explicit 为真）——所以 v2 契约是**`-y` 不搭配 `-a`**，分发对齐全部由
> 装后 reconcile 按 catalog 规则完成，这比让 CLI 猜目标更可控。

| 通道 | 适用 | 主干动作 | 升级 | 卸载 |
|---|---|---|---|---|
| **CLI** | git 仓库来源、官方推荐 `npx skills add` 的纯目录式 skill | `npx skills add <owner/repo> -g --symlink -y` → doctor 验证落盘形态非 copy（M8）→ reconcile 对齐 catalog | `skills update -g` | `skills remove`；skillctl 扫尾查死链 |
| **厂商安装器**（开放类别） | 官方自带安装器/CLI（bsk 类）、插件市场（`/plugin install` 类）、App 随附（ego 类）、要求写规范文件（ponytail 类） | 安装前**副作用勘察**（读官方安装说明，摸清文件写哪/依赖/hooks/MCP/规范文件注入）；执行前后对注入点快照 diff；落盘归置或按分层登记 | 走厂商官方机制 | 官方机制 + 快照 diff 核对残留 |
| **本地无来源** | 自创、零散拷贝、无上游 | 实体直接落 canonical（撞名先 diff 询问）→ 分发 → 登记 | 直接改 canonical 文件，软链自动穿透 | skillctl 摘链后删实体 |

路由纪律：**skills CLI 是 git 来源的主干而非平行通道**。CLI 拥有获取、版本账、
canonical 落点的主权；skillctl 不重造这些能力。skillctl 的存在理由只有四：
① 跨通道统一视图（survey）；② 分发对账（reconcile）——**CLI 的分发是安装时刻
快照，永不为后装 harness 补链**（本机 ponytail 系 6 个 skill 零软链即此成因）；
③ 非 git 通道与例外主权登记（adopt）；④ 升级路由 fan-out 与漂移治理（doctor）。
升级先查账本通道归属再分派；通道不明时报告并询问，禁止跨通道猜着操作。

### 2.3 分发决策

**第一层：注册表机械写放规则**（覆盖场景，零推断零缓存）

```
harness 在 skills CLI 注册表内：
  globalSkillsDir == ".agents/skills"（或 readsCanonical 推导为 true）→ 不动作
  否则（品牌目录）→ 目录存在则补相对路径软链；已正确则跳过
```

注册表字段含 `globalReadsCanonical` 显式 override 与 `legacySkillsDirs` 等，
由上游随 npm 版本持续维护。此规则是纯字符串比较，不推断任何扫描行为。
避开注册表标注的 legacy 目录（防升级时被 CLI 清理）。

**第二层：注册表未覆盖的替补解析顺序**（实测 dsh、workbuddy 不在注册表内，非边缘）

```
harness 第一方证据（包内文档/配置 schema，如 dsh asar 内 README 的 roots 优先级表）
  → 现场取证（live probe）
    → 问用户
取证结果记 catalog：evidence_source + harness_version_at_probe + verifiedAt，
证据链必须可复盘。禁止猜。
```

**第三层：冲突处理与证据层级**

```
harness 第一方（包内文档/配置 schema/实测加载行为）
  > 实机观察（历史写入痕迹——注意其证明力有限，见 M13）
  > skills CLI 注册表（持续上游维护 + 显式语义字段，一等聚合源）
  > 其他厂商内嵌路径表（bsk 类，单一厂商产品的内嵌假设）
  > 冲突未解或皆无证据 → UNVERIFIED、只读不动作、报告用户
```

harness 第一方证据与注册表条目矛盾时，第一方证据赢，注册表条目视为腐烂，
catalog 记录 override 及证据。注册表与厂商内嵌表**不平级**（注册表有持续上游
维护与显式 `globalReadsCanonical` 语义字段）；厂商内嵌表仅作交叉验证，
**不构成 override 的充分条件**（M13）。

**第四层：干涉面控制**

hermes 策展类自有管理体系目录（特征：目录内有 `.curator_*` 等自管理文件）：
首次分发前向用户确认一次，授权决定记 ledger 的 `user_authorizations`
（机器状态，无保质期）。

**分发目标的精确定义**（存在性过滤的完整语义）：

```
分发目标 = 注册表覆盖（或替补取证确认）
         ∩ 品牌目录已存在于磁盘
         ∩ 不在负面清单（§2.6）
         ∩ 非 canonical 路径 harness（机械规则零动作）
         ∩ (managed_dir=true → 已获用户授权)
```

过滤顺序即上表顺序：先机械规则排除零动作 harness，再过滤不存在与负面清单，
最后过授权闸。目录不存在**不创建**（创建权只属于用户显式要求的场景）。

### 2.4 缓存时效治理（仅适用于第二层取证条目）

```
重验触发（任一命中）：
  ① harness 版本变化（版本号不可读时此触发器退化，条目标 degraded）
  ② verifiedAt 超龄（默认 30 天，用户可调）后的首次使用
  ③ doctor 漂移报警
重验成本 = 重跑一次替补取证程序

**超龄条目的使用限制**：重验完成前，超龄条目**禁止作为新建链的依据**
（只允许用于维护/摘除已有链）——防止过期知识扩散新影响面。
**用户手工标注（userOverride）永不覆盖**：刷新机制遇到用户显式标注的条目，
保留用户值并标注冲突，不静默改写。
```

### 2.5 生效程度登记与告知

**登记模型**：(skill × harness) 二元组，每格两级：

| 级别 | 含义 | 典型判据 |
|---|---|---|
| `content-active` | skill 内容可被该 harness 发现并调用（目录扫描可见） | harness 读取路径覆盖该 skill 实体/引用所在位置 |
| `fully-active` | skill 官方设计的完整能力可用（含自动注入、hooks、lifecycle） | skill 官方文档声明的激活机制在该 harness 存在且已接通 |

**判定证据分级**（与 §2.3 证据层级同构）：
1. skill 官方文档声明（如 superpowers `docs/porting-to-a-new-harness.md` 明示
   SessionStart 注入为硬性门槛）——第一方，决定性；
2. harness 第一方机制勘察（如 dsh bundle 体系存在 lifecycle 注入能力 [D3]）——第一方；
3. 实测运行行为（如 dsh 会话 catalog 实证 canonical 扫描 [D2]）——第一方级实测；
4. 推断不出 → **两级分别标 `UNVERIFIED(缺少<证据类型>，建议<取证动作>)`**，
   禁止默认 content-active，禁止"应该可用""大概率生效"类措辞——
   否则"装了但没生效"会从登记漏洞溜回来。

**告知模板（逐字句式）**：安装/升级报告收尾必须包含逐条 (skill × harness) 陈述：

```
内容级：<harness 列表> 已生效 / 未生效(<原因>) / UNVERIFIED(<缺什么证据>)。
完整级：<同上>；未生效时必须写明缺失的具体能力与用户可操作后果，
句式："官方要求的 <机制名> 在此 harness 无接入通道，每次会话需手动 <具体操作>"。
```

禁止措辞清单：「部分功能不可用」「可能不完整」「基本可用」——一律改写为
具体能力名 + 具体操作。

**生效验证的边界（诚实声明）**：doctor 的对账是文件层对账，**本规范不承诺验证
"skill 在 harness 运行时实际可见"**。生效登记的依据限于上述证据分级——包括
harness 暴露的**可查询运行时 catalog**（若该 harness 提供，probe 结果属第一方
行为证据）。除此之外不做运行时验证的假装——"文件层正确"与"运行时生效"之间的
残余风险如实标注，不掩盖。

### 2.5+ 桥接件规范（自建激活桥接件的硬性约束）

适用场景：skill 官方未提供某 harness 的激活接入，但该 harness 具备插件/
lifecycle 机制（范例：superpowers × dsh，[D3][D4]）。

1. **只引用不复制**：桥接件内禁止出现 skill 内容副本，注入文本只允许引用
   canonical 绝对路径。违反此条 = 制造第二份实体，违反不变量 1。
2. **走 harness 官方插件机制**（dsh 即 `dsh plugin --profile <name> add <pkg>` [D3]）。
   **红线切割（重要）**：禁止的是**我们手工改写**全局 AGENTS.md/CLAUDE.md 等用户
   规范文件来硬凑激活效果（superpowers 官方红线，规范继承）；但**厂商官方机制
   本身就是写规范文件的**（ponytail 类），其官方安装器按官方方式执行是合法路径——
   区别在"谁写、按谁的格式"：厂商写、按厂商格式（厂商卸载器才认得回），
   我们只做事前告知、快照 diff 护送、卸载核对，不代写不发明格式。
3. **登记入账**：`activation_artifacts` 记录 package、profile、installer 命令、
   injections 声明、removal 对称命令——**缺 removal 字段的桥接件不得安装**。
4. **快照 diff 护送**：安装前后对已知注入点做 diff 入账（点审计），卸载时凭账核对
   官方卸载是否清净，残留证据摆给用户人工决定。
5. **降级路径**：harness 无任何插件/注入机制时，唯一合法路径是如实降级——
   按 §2.5 模板报告 fully-active 未生效及手动操作方式，**禁止静默半残安装**。

### 2.6 负面清单（不碰清单）

- 项目级 skill（仓库内 `.claude/skills`、`.agents/skills` 等）：随 git 仓库走，不管；
- `.system`、`synced`、`learned`、`.` 开头目录：harness 自管，不碰；
- **`.cc-switch/skills`（及其他已识别为非 harness 的第三方同步器目录）：不是分发目标，永不写入**——它是实锤的同步器工作目录（M5/M12 的论据来源），枚举 `~/.*/skills` 的老习惯会把它当 harness，必须点名封堵。**负面清单内出现的指向 canonical 的链接计为违规项**——doctor 检出并列入收敛清单（需用户确认后摘除），不静默处理；
- 插件缓存内部结构（`~/.claude/plugins/` 等）：不透明、不管辖，只登记；
- hermes 策展体系：只观察。

**scope 级负面清单**（防范围蠕变，与路径级清单并列）：
- 不做跨机同步（每台机器的 catalog/ledger 各自独立，不发明同步协议）；
- 不替代 harness 自有的内部管理体系（hermes hub/curator 等）；
- 不做 skill 内容质量审计（规范管分布与生命周期，不管内容优劣）；
- 不留"假跨平台通用性"——本规范按 macOS/Linux 语义设计，Windows 适配
  在有真实需求时另行验证，不预先兼容。

---

## 第三部分 · 数据层

### 3.1 catalog（harness 事实缓存）

```jsonc
{
  "harness": "dsh",
  "mode": "reads-canonical | brand-dir | unknown",
  "brand_skills_dir": "~/.dsh/skills",      // mode=brand-dir 时
  "evidence_source": "vendor-doc | registry | live-probe | install-trace | user",
  // live-probe = 行为探测（实测加载/运行时 catalog 查询），第一方级证明力
  // install-trace = 写入痕迹（历史安装留下的文件/链接），仅佐证不作裁定（M13 教案）
  "evidence_detail": "asar README roots 表，rank 500 user-agents",
  "harness_version_at_probe": "x.y.z | null",
  "degraded": false,                         // 版本号不可读时 true
  "verifiedAt": "2026-12-27T15:00:00+08:00",
  "managed_dir": false,                      // 自有管理体系（hermes 类）→ true
  "external_writers": ["cc-switch"],         // 观察到的第三方写者
  "registry_override": null                  // 第一方证据推翻注册表时记录
}
```

### 3.2 ledger（只记不可重建信息）

机器状态与知识缓存**分字段存放**（知识尽量住 catalog，ledger 只留指针）：

```jsonc
{
  "skills": {
    "<name>": {
      "channel": "cli | vendor-installer | plugin | manual-local",
      "source": { "url": "...", "commit": "...", "vendor_manager": "bsk | plugin@id | app-bundled | null" },
      "distribution_overrides": [],        // 用户手动 link/unlink 的意图
      "injection_snapshots": [],           // 快照 diff 存档路径列表
      "activation_artifacts": [],          // 插件包名/profile/injections/对称卸载命令
      "user_authorizations": {},           // 如 hermes 目录分发授权（机器状态，不过期）
      "activation_status": {}              // (skill×harness) 生效登记指针/摘要
    }
  }
}
```

冲突规则：磁盘是唯一权威；账本与磁盘矛盾即账本腐烂，doctor 标记并修复，无需仲裁。
`.skill-lock.json` 只读镜像（M6），其管辖范围以它为准，不重复记账。

### 3.3 dsh 事实包（第一人称取证，作为 catalog 初始数据范例）

```
[D1] dsh 原生扫描 ~/.agents/skills，roots 优先级（dsh-skill-filesystem 官方 README）：
     100 project-dsh / 200 project-agents / 300 customSkillDirs
     400 user-dsh ~/.dsh/skills（排除 .system）/ 500 user-agents ~/.agents/skills
     支持软链、目录监听热更新、软链打开时 references/scripts 相对资源正常加载。
[D2] 实证：dsh catalog 中 ponytail 全系/obsidian 系/defuddle/grill-me 可见，
     而 ~/.dsh/skills 仅 2 条软链——canonical 扫描是运行中行为。
     （推论：那 2 条软链为冗余，迁移阶段处理）
[D3] dsh 插件体系：bundle（Cordis），dsh plugin --profile <name> add <package>；
     支持 contextFileName 注入与 lifecycle 回调——SessionStart 类注入能力存在，
     但 superpowers 官方无 dsh bundle。
[D4] superpowers×dsh 正规解 = 薄桥接 bundle（引用 canonical 路径、不复制内容），
     作为"自建桥接件"条款的范例。
```

---

## 第四部分 · 所有权分层

**tier 按生命周期所有权划分，与实体位置正交**——判定轴是"谁有权写实体"，
不是"实体在哪"：治理方式由所有权决定，不由位置决定。位置不变量（单一权威实体）
只约束 T1 与"T2 位置在 canonical"的部分。

| Tier | 所有权 | 位置形态 | 治理 |
|---|---|---|---|
| T1 规范全权 | 本规范（CLI 通道 + manual-local） | 必须在 canonical | 全权管理：唯一实体、分发、升级路由、卸载 |
| T2 厂商生命周期 | 厂商通道（bsk / orca / ego / 插件市场） | **两种皆合法**：在 canonical 内（browser-skill、orca-cli、orchestration）或在厂商目录/插件缓存（ego、superpowers-as-plugin） | 升级卸载走厂商官方通道，规范只登记+引用+分发引用；**带厂商哈希账的实体（`.bsk-source` 类）禁止手改**——手改即腐，厂商升级会停摆或覆盖；官方插件通道安装的走插件管理器，内部结构不管辖。自建桥接件只许引用 canonical 路径，不得复制内容 |
| T3 harness 自管 | harness 自身（hermes 策展、codex `.system`、平台同步） | 不管辖 | 只观察：**survey 盘点必须列入**（标注 tier=T3），除此之外零操作 |

**T2 链法规则**：harness 目录的引用必须指向 canonical 汇聚点（实体在 canonical
的直接指；实体在外部的经 canonical 外链软链中转），**禁止直链厂商路径绕过
canonical**——否则 canonical 失去"全机唯一汇聚入口"意义，survey 看不见完整图谱，
盘点与卸载对不上账。

## 第五部分 · skillctl 命令契约

**通用纪律**（写死在代码，非提示词）：全部幂等；`lstat` 先于一切删除；
删软链只准 `os.unlink`（无 `-r`、无尾斜杠）；替换前 `realpath` 校验归属；
枚举排除 canonical 自身与负面清单；实体副本冲突一律停下问用户；
涉及副本的操作先备份；事务日志 + 回滚。
**自举条款**：skill-manager 自身的安装必须能被 skillctl 管理——这是工具验收的第一条测试。
**可判定性纪律**：doctor 的每个检查项必须**机器确定性可判定**（有明确的真/假判据）；
需要 LLM 语义判断的检查不许进 doctor——进了就是判断漂移从工具层重新渗入的后门，
此类判断属于规范决策层，输出为建议而非判定。

| 命令 | 职责 | 关键语义 |
|---|---|---|
| `survey` | 聚合扫描 T1-T3 + 生效程度，输出全机 skill 全景 | "装了什么"的唯一权威答案（M1）。**人机双模输出**：默认人类可读表，`--json` 输出结构化机器模式（tier/channel/链路矩阵/生效登记）——LLM agent 是主要消费者，输出格式不定则漂移从输出层重新渗入 |
| `link/unlink <skill>` | 手动维护入口（M3 降格后唯一） | 只补缺/只摘确认归属的软链。**语义警告**：unlink 只摘分发入口，**不构成卸载**（实体与 CLI 账本不动）；对 reads-canonical harness 物理无意义（入口在 canonical 本身，无链可摘）——把 unlink 当卸载用会留下实体孤儿 |
| `reconcile <skill>` | 对照分发意图报告分歧 | 默认只报告不动作（M14）；用户确认后收敛 |
| `adopt` | 厂商安装器装完后勘察落盘形态，归置或登记 | 执行前后快照 diff 注入点 |
| `doctor` | 漂移检测 + 装后强制对账 | 链变副本、死链、账本漂移、负面清单违规链、外部写者改动、catalog 超龄；**对账通过才算安装完成**。**drift 只报告不自动修复**——成因不可仅凭磁盘重建（半成品 update vs 手工同步无法区分），列出可能成因由用户确认后以官方通道对齐，禁止凭猜测动手。**冗余链分级标注**：按来源区分 `upstream-consistent`（上游注册表/写者的机械行为产物，上游自洽但与本规范 catalog 冲突——默认容忍、不进收敛清单，除非用户明确要求严格遵守 catalog）与 `manual`（手工/不明来源/无法归因，常规收敛候选）——不分级则未来每次上游安装都制造新的"违规"噪音，且**摘除会被上游重建的链不是收敛是制造永久拉锯**。此类冲突的根治路径：向上游注册表提交修正（知识上游化原则），而非本机反复摘除 |
| `upgrade` | 按通道 fan-out 到官方升级通道 | 仅非 CLI 通道；结束后 doctor 复验 |

---

## 第六部分 · 迁移计划（本机现状 → 目标态）

### 现状盘点（2026-12-27 实测 + inventory worker 核验）

canonical 共 21 条目，归属（inventory worker 核验 + tier 正交修正版）：
**T1 规范全权 15**（CLI 通道，lockfile 在册 15 条——Content Research Writer、
defuddle、find-skills、json-canvas、knap、obsidian×4、ponytail×6、skill-manager）、**T2 厂商生命周期-canonical 内 3**
（browser-skill 带 `.bsk-source`；orca-cli、orchestration 为 orca 产品随附——
`~/.agents/.orca-skill-digests/` 机制痕迹在册，**非 manual-local**：手工改它们
会被 orca 升级整体覆盖，升级路由必须走 orca 渠道）、**T2 厂商生命周期-外部 1**
（ego-browser 外链登记）、**unknown 2**（grill-me、info-quality-auditor——
待用户确认来源后定通道）。

inventory 暴露的四个关键事实：

1. **账本腐烂活例**：skill-manager 的 lockfile commit 停在 Initial commit，
   但实体内容已是 main HEAD——升级账本与实际状态有口径缝隙，
   是 doctor 漂移检测的第一个真实测试用例；
2. **CLI 分发从未在本机生效的铁证**：lastSelectedAgents 12 家与本机 8 个目录
   **零重合**，本机现存分发全部为手工/其他工具所为——reconcile 从第一天起
   就必须挑大梁，不是锦上添花；
3. **key ≠ dirname 不能假设**：content-research-writer 的 lockfile key（显示名）、
   skillPath（content-writer）、目录名三方互不一致——adopt/survey 的归属判定
   必须显式处理三方命名映射；
4. **ego-browser 双跳绕过 canonical**：claude/hermes/workbuddy 的链接直链厂商路径
   （`~/.local/share/ego/ego-skills`）不经过 canonical——canonical 里的同名外链
   形同虚设。

关键欠账：ponytail 系及多数 CLI skill **在全部 harness 品牌目录零软链**
（CLI 快照不补链的实证）；browser-skill、skill-manager 在 `~/.claude/skills`、
`~/.codex/skills`、`~/.dsh/skills` 等目录有手工绝对路径软链（其中 codex/dsh 的
对 canonical 已原生可见，属冗余——M7/M13/D2）；软链相对/绝对风格混用。


### 自举自检（done 标准第 6 条，2026-12-27 干跑结果）

用本规范规则推演 skill-manager 自身的安装状态——规范管不了自己的安装即自杀。

**事实取证**：
- lockfile：commit `65911e9`（Initial），skillFolderHash `45efcd…`；
- 实体：`~/.agents/skills/skill-manager`（非 git checkout），内容与上游 main HEAD
  （`7f8dac4`）逐字节一致，但 sha1 与 lockfile 记录的 hash **不符**；
- 分发：7 条软链，全部**绝对路径**（违反 M10 相对路径统一）；
  其中 `~/.cc-switch/skills` 在负面清单内（违规项）、`~/.codex/skills` 冗余（M7）、
  `~/.dsh/skills` 冗余（[D2]）、`~/.hermes/skills` 在授权闸内（未经确认）。

**规范机制干跑结论**：
1. doctor 漂移检测**应能检出**：账本 commit/hash 与实体实际内容不一致——
   此类"实体已变、账本未动"的成因无法仅凭磁盘重建（可能是半成品的 update、
   可能是手工同步），**规范裁决：如实报告为 drift，列出两种可能，由用户确认后
   以官方通道（`skills update`）对齐，禁止凭猜测自动修复**；
2. 分发对账（reconcile）输出四项违规/待决：绝对路径转相对（M10）、负面清单
   违规链（待确认摘除）、冗余链（待用户确认）、hermes 授权闸
   （首次确认流程）——全部属"报告+确认后执行"，无一可静默处理，符合 M14。
   **冗余链来源裁决**（codex O1 + 注册表取证）：`~/.codex/skills` 的两条链
   **非 CLI 产物**——v1.12.2 注册表中 codex 的 globalSkillsDir 即 `.agents/skills`，
   CLI 不会为 codex 建品牌目录链接；且 `~/.codex/skills` 被 CLI 标注为
   `legacyGlobalSkillsDirs`（CLI update 会主动清理其中的冗余链）。故两条链
   属 manual 级冗余，摘除安全、无重建风险、且 CLI 升级时本就会顺手清理——
   codex 本体已确认其内容纯冗余（O1 裁决），迁移列入最低优先级摘除候选；
3. 升级路由判定：channel=cli（lockfile 在册）→ 升级走 `skills update -g`，
   不跨通道——但前提是 drift 先对齐，否则升级基线不可信。

**自检结论**：规范机制能完整描述并处置自身的混乱状态，无盲区；
但暴露一条文本缺口——**drift 的"不可自动修复"原则此前未写明**，已补入 doctor 契约。

### 六阶段

```
阶段 0  备份基线：canonical 全量快照 + 各 harness skills 目录清单存档
        （**备份必须保留链接结构本身**——tar 默认解引用会把软链变成实体副本，
        而迁移操作的对象正是链接结构；用 `tar` 不加 `-h`/`--dereference`）
阶段 1  只读盘点：survey 初版（手工脚本即可），产出分类决策表，不改任何东西
阶段 2  冻结外部写者：cc-switch skillSyncMethod 现状与用户确认（只告知选项，不代改）
阶段 3  部署 skillctl + 初始登记：账本/catalog 建立，自举测试通过（skillctl 管理 skill-manager 自身）
阶段 4  单点验证分发规则：
        - 摘除 ~/.codex/skills、~/.dsh/skills 中冗余链（待 codex 裁决 O1 + 用户确认）
        - 统一现存软链为相对路径（逐条列出，用户确认）
阶段 5  小步收敛：
        - ponytail 系补链（用户确认后，按注册表规则补 ~/.claude/skills 等品牌目录）
        - ego-browser 直链收敛：claude/hermes/workbuddy 的直链厂商路径引用
          改指 canonical（汇聚点规则，先验证 harness 经双层软链解析无碍）
        - hermes 策略定夺（首次确认流程）
        - 每项独立确认、独立回滚点，禁止打包一把梭
        - 迁移总则：**不确定就不减配，只增配**——harness 行为未验证前维持现状
          链不动（M14 的操作化表述）
```

### 待用户拍板的决策点（控制在最少）

1. 迁移阶段 4-5 的各项删除/改动授权（逐项确认，可全部拒绝只看报告）；
2. catalog 超龄阈值默认值（建议 30 天）；
3. superpowers 类需注入 skill 的取舍偏好：默认接受降级手动触发，还是优先寻找/编写桥接 bundle。

---

## 附：开放项状态

- O1 codex 对 `~/.codex/skills` 两条链的第一人称裁决（推定：冗余该摘；举证责任在 codex）——**不阻塞本文档，阻塞迁移阶段 4**
- O4 工具形态：单文件 `scripts/skillctl.py` 随仓库版本化 + 自测试（膨胀到需要独立发布周期时再拆）
- O5 生效层级 probe 程序细节：读官方文档指引（写入 SKILL.md 决策层）
