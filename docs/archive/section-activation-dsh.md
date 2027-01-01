> **[MERGED] 本节内容已完整吸收进 docs/skill-management-spec-v2.md 的 §2.5/§2.5+，此处仅作署名原作存档，不再维护。以主文为准。**

# §A 激活层细则与桥接件规范（dsh 执笔段，待合并入 final-draft）

> 本节扩写 final-draft §1.5，落实 M11（激活机制出规、生效程度登记入规）与
> "快照 diff 管事后审计、生效登记管事前告知"的两翼分工。
> dsh 第一人称事实来源已核验（包内官方文档 + 本会话运行实证），标注 [D1]-[D4]。

## A.1 生效程度登记模型

登记单元 **(skill × harness) 二元组**，每格两级：

| 级别 | 含义 | 典型判据 |
|---|---|---|
| `content-active` | skill 内容可被该 harness 发现并调用（目录扫描可见） | harness 读取路径覆盖该 skill 实体/引用所在位置 |
| `fully-active` | skill 官方设计的完整能力可用（含自动注入、hooks、lifecycle） | skill 官方文档声明的激活机制在该 harness 存在且已接通 |

判定证据分级（与 §1.3 证据层级同构）：
1. skill 官方文档声明（如 superpowers `docs/porting-to-a-new-harness.md` 明示
   SessionStart 注入为硬性门槛）——第一方，决定性；
2. harness 第一方机制勘察（如 dsh bundle 体系存在 lifecycle 注入能力 [D3]）——第一方；
3. 实测运行行为（如本会话 catalog 实证 canonical 扫描 [D2]）——第一方级实测；
4. 推断不出 → **两级分别标 UNVERIFIED(<缺什么证据>)**，禁止默认 content-active，
   禁止"应该可用"类措辞。

## A.2 告知模板（逐字句式，禁止模糊化）

安装/升级报告收尾必须包含逐条 (skill × harness) 陈述：

```
内容级：<harness 列表> 已生效 / 未生效(<原因>) / UNVERIFIED(<缺什么证据>)。
完整级：<同上>；未生效时必须写明缺失的具体能力与用户可操作后果，
句式："官方要求的 <机制名> 在此 harness 无接入通道，每次会话需手动 <具体操作>"。
```

禁止措辞清单：「部分功能不可用」「可能不完整」「基本可用」——一律改写为
具体能力名 + 具体操作。UNVERIFIED 标准写法：`UNVERIFIED(缺少 <证据类型>，
建议 <取证动作>)`。

## A.3 桥接件规范（自建激活桥接件的硬性约束）

适用场景：skill 官方未提供某 harness 的激活接入，但该 harness 具备插件/
lifecycle 机制（范例：superpowers × dsh，[D3][D4]）。

1. **只引用不复制**：桥接件内禁止出现 skill 内容副本，注入文本只允许引用
   canonical 绝对路径（如 `~/.agents/skills/<name>/SKILL.md` 的读取指令）。
   违反此条 = 制造第二份实体，违反不变量 1。
2. **走 harness 官方插件机制**：dsh 即 `dsh plugin --profile <name> add <pkg>`
   [D3]；禁止手改全局 AGENTS.md / CLAUDE.md 等用户规范文件来硬凑激活效果
   （superpowers 官方红线，规范继承）。
3. **登记入账**：`activation_artifacts` 记录 package、profile、installer 命令、
   injections 声明（注入了什么 context/hook）、removal 对称命令——缺 removal
   字段的桥接件不得安装。
4. **快照 diff 护送**：安装前后对已知注入点做 diff 入账（点审计），卸载时凭账核对
   官方卸载是否清净，残留证据摆给用户人工决定。
5. **降级路径**：harness 无任何插件/注入机制时，唯一合法路径是如实降级——
   按 A.2 模板报告 fully-active 未生效及手动操作方式，**禁止静默半残安装**。

## A.4 dsh 事实包引用（规范文本可引用的锚点）

- [D1] dsh roots 优先级：100 project-dsh / 200 project-agents / 300 custom /
  400 user-dsh ~/.dsh/skills / 500 user-agents ~/.agents/skills；支持软链、
  目录监听热更新、软链打开时相对资源正常加载（@deepseek-ai/dsh-skill-filesystem
  官方 README，包内取证）。
- [D2] 运行实证：本会话 catalog 中 ponytail 系/obsidian 系等可见而
  ~/.dsh/skills 仅 2 条软链 → canonical 扫描为运行中行为。
- [D3] bundle 体系（Cordis）：`dsh plugin --profile <name> add <package>`，
  声明 contextFileName 注入与 lifecycle 回调 → SessionStart 类注入能力存在。
- [D4] superpowers 官方无 dsh bundle（支持列表 17 家无 dsh）→ 桥接件规范 A.3
  是其正规接入路径。
