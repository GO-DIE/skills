# skill 统一管理规范 · 最终草案 v0.1

> 状态：三方讨论收敛稿骨架，供 codex / dsh 对文本攻击。
> 编写：Claude。输入：组内七轮讨论 + 评审会话遗产 + 两份盲评方案。
> 标记约定：[共识]=三方已冻结；[裁决]=已裁定待确认；[开放]=未收敛。

---

## 0. 已决事项纪念碑

以下问题已在评审会话或本次三方讨论中拍死。规范的任何后续修订**不得重新打开**，
除非有新的生态级事实推翻其前提。每条注明裁定依据。

| # | 已决问题 | 裁定 | 依据 |
|---|---|---|---|
| M1 | "装了哪些 skill"的权威答案 | `skillctl survey` 重建视图，**不是** `ls ~/.agents/skills` | hermes 策展 62、codex .system 7、Claude 插件缓存 827 个 SKILL.md 永远不进 canonical 但属合法安装 |
| M2 | "一处实体"强形式 | 错误。改为"单一权威实体 + 所有权分层" | ego-browser 实体在 .app bundle 内、插件实体在插件缓存，皆为官方正常形态 |
| M3 | per-harness 定向安装 | **不支持**。默认全机生效；"从某 harness 摘除入口"降格为手动维护命令 | 评审会话用户原话："放 ~/.agents/skills 的话所有支持的都会生效，这个是允许的……是不是就不需要支持指定安装给哪个 harness 了" |
| M4 | 遮蔽机制的正确表述 | 软链遮蔽**不可能**导致内容过期（同一 inode）。真实风险只有三：①同名**实体副本**遮蔽 canonical（收敛问题）②canonical 整目录替换时 watcher 丢事件（热重载降级，与软链无关）③冗余链扩大被外部写者改写的表面积（维护问题） | 三轮辩论清算；错误机制若写入规范会诱导执行者"修复"无害链接 |
| M5 | 零固化知识的正确语义 | 规范**文本**零知识；知识合法存在于三处：上游持续刷新的注册表、带证据时效的 catalog 缓存、机器状态（用户决定）。宣称"零知识一律照发"本身含三个隐性假设，不是零知识 | dsh 第五轮论证；cc-switch 实锤 |
| M6 | .skill-lock.json | 只读镜像、绝不双写。其 key 为显示名非目录名、有空 hash 腐烂条目、格式为 CLI 内部实现细节 | 全场 unanimous + 实证 |
| M7 | 原生扫 canonical 的 harness | **不补链**。理由：冗余且徒增表面积（非内容遮蔽）。`~/.codex/skills`、`~/.dsh/skills` 中对 canonical 已可见 skill 的链接属历史冗余，迁移阶段在用户确认后摘除 | 注册表机械规则 + dsh 第一人称实证 |
| M8 | 安装器行为 | "用了 skills CLI 就等于单实体"为假：单 agent 安装时 defaultInstallMode 走 copy。主干调用必须显式 `-g --symlink -y`，装后必验证落盘形态 | 评审沙箱实测 |
| M9 | LLM 与 shell | 文件增删改一律过工具；LLM 永不现场拼 rm/ln。尾斜杠穿透、ln 非幂等、自指链接全为实锤事故 | 三方独立收敛 |
| M10 | 软链路径风格 | 统一**相对路径**（与 skills CLI 行为一致）。本机相对/绝对混用是既成不一致事实 | 本机勘察 |
| M11 | 注入层归属 | 激活**机制**出规（不代做、不发明），生效**程度登记**入规。快照 diff 管"注入了什么怎么还原"（事后审计），生效登记管"怎样算生效、当前到什么程度"（事前告知），两翼缺一不可 | dsh/Claude 合流，codex 快照 diff 提议 |
| M12 | 外部写者 | 只观察、标注、告警、对账，**不阻止**。用户自装的同步工具（cc-switch auto）是其主权 | dsh 第五轮 |
| M13 | kimi-code 类"冲突" | 仲裁前先审查"证据实际证明了什么"。bsk 写 `~/.kimi-code/skills` 不证明 kimi 不读 canonical；实机有链接不证明 harness 需要链接。表面冲突 ≠ 真冲突 | Claude 第七轮重裁 |

---

## 1. 规范正文（决策层，一页）

### 1.1 三条不变量 [共识]

1. **单一权威实体**：本规范管理的目录式 skill，用户级实体有且仅有一份，位于
   `~/.agents/skills/<name>/`。任何 harness 目录中不得存在同一 skill 的第二份内容副本；
   允许的形态只有：指向 canonical 的相对路径软链，或不存在。
   例外按所有权分层登记（§3），不构成违规。
2. **分发即引用**：分发决策按 §1.3 解析顺序执行；凡分发，只建软链，不复制实体。
3. **生效显式化**：每个 skill 的每次安装，收尾必须如实报告其生效程度（§1.5），
   不允许"装了但没生效"静默发生。

### 1.2 通道路由 [共识]

- **git 来源 skill 的主干是 skills CLI**（获取、版本账、canonical 落点）。
  调用契约：`npx skills add <owner/repo> -g --symlink -y`（显式、永不省略）；
  装后由 `skillctl doctor` 验证落盘形态确为实体+软链而非 copy（M8）。
- skillctl **不重造** CLI 已覆盖的能力。skillctl 的存在理由只有四：
  ①跨通道统一视图（survey）②分发对账与历史欠账收敛（reconcile——CLI 的分发是
  安装时刻快照，永不为后装 harness 补链，这是 ponytail 系零软链的成因）
  ③非 git 通道与例外主权登记（adopt）④统一升级路由与漂移治理（upgrade/doctor）。
- 升级路由：先查账本通道归属再分派——bsk 装的走 `bsk update`、插件装的走插件管理器、
  CLI 装的走 `skills update`。通道不明时报告并询问，**禁止跨通道猜着操作**。

### 1.3 分发决策 [共识 v2，dsh 第六轮修正版]

**第一层：注册表机械写放规则（覆盖场景，零推断零缓存）**
```
harness 在注册表内：
  globalSkillsDir == ".agents/skills"（或推导 readsCanonical=true）→ 不动作
  否则（品牌目录）→ 存在性过滤后补相对路径软链
```
此规则是纯字符串比较，不推断任何扫描行为，不需要取证缓存。

**第二层：注册表未覆盖的替补解析顺序**（实测 dsh、workbuddy 不在注册表内，
非边缘情况）
```
厂商第一方声明（harness 包内文档/配置 schema，如 dsh asar 内 README 的
  roots 优先级表）
  → 现场取证（live probe）
    → 问用户
取证结果记 catalog：evidence_source + harness_version_at_probe + verifiedAt，
证据链必须可复盘。
```

**第三层：冲突处理**
harness 第一方证据（自家文档/实测加载行为）与注册表条目矛盾时，第一方证据赢，
注册表条目视为腐烂，catalog 记录 override 及证据。**纪律：判冲突前先审证据
证明力**（M13）——"厂商邻近工具写了某目录"或"实机存在某链接"都不构成
"harness 读取行为"的证据，表面冲突不触发 override。

- hermes 策展类自有管理体系目录：首次分发前向用户确认一次，授权决定记 ledger
  （机器状态字段，见 §2.2）。

### 1.4 缓存失效触发 [共识，仅适用于注册表未覆盖条目]

注册表覆盖的分发决策无缓存（纯机械规则，每次现算）。仅第二层替补取证的结果
需要时效治理：

```
重验触发（任一命中）：① harness 版本变化（不可读版本号时此触发器退化，如实标注
degraded）② verifiedAt 超龄（默认 30 天，待用户确认）后的首次使用
③ doctor 漂移报警
```

### 1.5 生效程度登记与告知 [共识]

- 登记单元：**(skill × harness) 二元组**，每格两级：
  `content-active`（目录可发现可调用）/ `fully-active`（官方设计的完整能力可用，
  含 SessionStart 注入等激活机制）。
- 判定依据：skill 官方文档声明（如 superpowers 官方明示注入要求）+ harness 机制勘察；
  不确定标 UNVERIFIED。
- 告知模板（禁止模糊措辞）：安装报告必须分别陈述两级，例如——
  "内容级：dsh/claude-code 均已生效；完整级：**未生效**——官方要求的 SessionStart
  自动注入在此 harness 无接入通道，每次会话需手动 `/using-superpowers` 或明确要求加载。"

### 1.6 负面清单 [共识]

项目级 skill 不管（随 git 仓库走）；`.system`、`synced`、`learned`、`.` 开头目录不碰；
hermes 策展体系只观察；插件缓存内部结构不透明不管辖。

---

## 2. 数据层

### 2.1 catalog 模式 [共识骨架，字段细节开放]

```jsonc
{
  "harness": "dsh",
  "mode": "reads-canonical | brand-dir | unknown",
  "brand_skills_dir": "~/.dsh/skills",   // mode=brand-dir 时
  "evidence_source": "vendor-doc | registry | live-probe | user",
  "harness_version_at_probe": "x.y.z",    // 不可读则 null + degraded:true
  "verifiedAt": "2026-12-27T...",
  "managed_dir": false,                   // hermes 类自有管理体系 → true
  "external_writers": ["cc-switch"]       // 观察到的第三方写者标注
}
```

### 2.2 ledger 模式（只记不可重建信息）[共识]

两类字段必须分开（dsh 第五轮，本轮冻结）：
- **机器状态**（用户意图，无保质期）：`channel`（cli/vendor-installer/plugin/manual-local）、
  `source`（url+commit）、`vendor_manager`、`distribution_overrides`、
  `injection_snapshots`（前后 diff 存档路径）、`activation_artifacts`（插件包名/profile/
  注入声明/对称卸载命令）、`user_authorizations`（如 hermes 目录分发授权）。
- **知识缓存**（会过期，带 verifiedAt）：探测所得 harness 事实——**此类尽量住 catalog
  而非 ledger**，ledger 里只留指针。
- 冲突规则：磁盘是唯一权威；账本与磁盘矛盾即账本腐烂，doctor 标记并修复，无需仲裁。

---

## 3. 所有权分层 [共识]

| Tier | 范围 | 治理 |
|---|---|---|
| T1 受管 | canonical 目录式实体 | 全权管理：唯一实体、分发、升级路由、卸载 |
| T2 厂商 runtime 托管 | ego-browser 类 | 实体不搬迁；canonical 放外链软链登记；卸载只摘链 |
| T3 插件市场 | Claude plugins、superpowers-as-plugin | 官方插件通道安装；登记生效程度与卸载命令；内部不管辖 |
| T4 harness 自管 | hermes 策展、codex .system、平台同步 | 只观察，不入盘点例外清单之外的操作 |

---

## 4. skillctl 命令契约 [共识骨架，算法细节开放]

通用纪律（写死在代码，非提示词）：全部幂等；lstat 先于一切删除；删软链只准
`os.unlink`（无 -r、无尾斜杠）；替换前 realpath 校验归属；枚举排除 canonical 自身
与负面清单；实体副本冲突一律停下问用户；涉及副本的操作先备份；事务日志+回滚。

- `survey`：聚合扫描 T1-T4 + 生效程度，输出"本机 skill 全景"（唯一权威视图）
- `link/unlink <skill>`：手动维护命令（M3 降格后的唯一入口）
- `reconcile <skill>`：对照分发意图报告分歧，确认后收敛；历史残留默认不动（评审遗产：
  安装只增不改，调整必须明示）
- `adopt`：厂商安装器装完后勘察落盘形态，归置或登记；执行前后对注入点做快照 diff
- `doctor`：漂移检测（链变副本、死链、账本漂移、外部写者改动）+ catalog 超龄重验 +
  装后强制对账（**对账通过才算安装完成**）
- `upgrade`：按通道 fan-out 到各官方升级通道；结束后 doctor 复验

---

## 5. 迁移计划（本机现状 → 目标态）[骨架，待 dsh inventory 数据填充]

阶段 0 备份基线 → 阶段 1 只读盘点分类 → 阶段 2 冻结外部写者（cc-switch 同步策略
与用户确认）→ 阶段 3 部署 skillctl + 初始登记 → 阶段 4 单点验证分发规则
（含摘除 `~/.codex/skills`、`~/.dsh/skills` 冗余链的确认流程）→ 阶段 5 小步收敛
（ponytail 系补链、混用软链风格统一为相对路径、hermes 策略定夺）。

---

## 6. 开放项

- O1: codex 对 `~/.codex/skills` 两条链的第一人称裁决（M7 已给推定答案，举证责任在 codex）
- ~~O2: 仲裁顺序~~ → 已收敛（§1.3 v2：注册表机械规则优先，厂商第一方证据
  仅在矛盾时 override 注册表条目；替补顺序只作用于未覆盖场景）
- O3: 超龄阈值 N 天取值
- O4: 工具形态确认：单文件 `scripts/skillctl.py` 随 skill 仓库版本化 + 自测试，
  skill-manager 自身必须可被本工具管理（自举约束）
- O5: 生效层级判定的 probe 程序细节（读官方文档的具体指引）
