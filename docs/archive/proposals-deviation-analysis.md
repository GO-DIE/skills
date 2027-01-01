# 盲评方案偏差分析（proposal-claude / proposal-dsh vs v2 规范）

> 作者：codex ｜ 日期：2026-12-27 ｜ 状态：收官质量保险，不阻塞用户决策
> 输入：`/tmp/skill-proposals/proposal-claude.md`（48KB）、`proposal-dsh.md`（89KB）
> 基准：`docs/skill-management-spec-v2.md`（本分支冻结文本，下称 v2/v3）
> 约束（Claude 第二十三轮）：只产偏差表，不重开纪念碑；增量列为 v1.1 候选，
> 不进冻结文本；仅在发现 v3 实质缺陷时回群报警——**本次未发现 v3 实质缺陷**。

## 一、结论速览

- 三态统计：「v3 已覆盖」居多；「v1.1 候选输入」7 项；「v3 实质缺陷」**0 项**。
- 两份盲评共踩中 5 个 v3 已立碑的坑——盲写状态下踩坑率反向验证了纪念碑的必要性。
- 最有价值的未吸收增量集中在 proposal-dsh 的工具工程细节（输出信封、回滚命令、
  quarantine、refresh/self-check）与 proposal-claude 的 repair 分级。

## 二、工人方案踩坑实录（验证纪念碑，不反向质疑碑文）

| # | 出处 | 踩坑内容 | 对应纪念碑/条款 |
|---|---|---|---|
| P1 | proposal-claude §4.1 | 安装序列用 `-a` 显式指定 harness 列表——显式 `-a` 会触发 `createMissingAgentRoot` **创建不存在的 harness 目录**，污染面扩大 | §2.2 实证（`-y` 不搭配 `-a`） |
| P2 | proposal-claude §4.1 | `npx skills add -g --yes` 未显式 `--symlink`，擦边 copy 陷阱 | M8 |
| P3 | proposal-dsh §5.1/5.2 | 链风格主张**统一绝对路径**（对已存相对链不强制改）——与相对路径统一相反；其"避免 churn"理由部分成立，但方向性冲突 | M10 |
| P4 | proposal-dsh §4.1/§5.2 | 分发仍带行为推断色彩（按 harness 实际怎么读分类执行 + 逐项验证），而非注册表机械规则——此争论已死 | §2.3 |
| P5 | proposal-dsh §5.5 | 建议"在 cc-switch 关闭 skill 同步"——外部写者只观察不阻止，用户工具是其主权 | M12 |

注：proposal-dsh §5.2 自标 UNVERIFIED 的"`-a codex` 是否顺带建链"恰好被 v3 §2.2 的
源码级实证回答（`-y` 不读 lastSelectedAgents）——工人猜对了疑点，v3 给了答案。

## 三、v3 已覆盖（抽样对照，非穷举）

| 工人方案要点 | v3 对应 |
|---|---|
| 主权分层 / 放弃一处实体强形式 | M2 + 第四部分（v3 已进一步正交化：tier 按生命周期所有权） |
| 双账本 / 只读镜像 lockfile | M6 + §3.2 |
| 事务日志、幂等、lstat/unlink 纪律 | 第五部分通用纪律 |
| catalog verifiedAt + 版本 + 证据来源 | §2.4 + §3.1 |
| 本地无来源 adopt 流程、撞名 diff 询问 | §2.2 本地无来源通道 |
| 验证"L3 不可得时不得宣称生效" | §2.5 生效验证的边界（诚实声明） |
| 迁移六阶段、备份锚点 | 第六部分（且已含自举干跑） |
| YAGNI 边界、stale 禁建新链、备份不跟随软链、audit 可判定性、cli_registry_version | 已随交叉挑错吸收合并（commit 4f63217 等） |

## 四、v1.1 候选输入（v3 未覆盖或未明示的增量，冻结期不并入）

| # | 候选 | 出处 | 价值与风险 |
|---|---|---|---|
| C1 | **统一输出信封契约**：所有命令输出 `{ ok, command, txid?, changed[], skipped[], warnings[], errors[], data }`；`--json` 时 stdout 仅 JSON、人读信息走 stderr | proposal-dsh §5.1 | v3 只规定了 survey 双模，未规定全命令面输出契约；LLM 消费友好。低风险，纯增益 |
| C2 | **`skillctl rollback <txid>`**：按 plan 逆操作回滚（校验路径未被再次改动） | proposal-dsh §5.1 | v3 只写"事务日志+回滚"原则，没有命令级承诺。需配套 plan 存储格式 |
| C3 | **quarantine（隔离区）模式**：重复实体副本不删除，移入 quarantine 目录并建链——比"备份"更明确的中间态，配合 `--replace-copy`（仅当副本与实体哈希一致才自动） | proposal-dsh §5.1/5.2 | 与 M14"安装只增不改"兼容（显式 flag 触发）。比 v3 现状"停下问用户"多了一条可机械执行的安全路径 |
| C4 | **`skillctl refresh <id>`**：manual-local 手改实体后重算 hash——区分"用户有意修改"与"篡改/漂移"，消除 doctor 对 manual 通道的永久误报 | proposal-dsh §5.1/4.6 | v3 对 manual-local 漂移没有分流机制，doctor 会把每次手改都报成 drift |
| C5 | **`skillctl self-check`**：检查 npx 缓存版本/bsk 版本与账本记录一致性 | proposal-dsh §5.1 | 与 cli_registry_version 吸收项互补；低成本 |
| C6 | **`repair` 分级**：仅自动修"确定性正确"项（重建指向 canonical 的缺失软链、清死链）；副本删除/实体移动永不自动 | proposal-claude §3.4 | v3 的 doctor 是"drift 只报告不自动修复"一刀切；存在一个更细的可证安全子集。与 M14 的张力需仲裁：死链清理算不算"清理历史残留"？建议 v1.1 明确 |
| C7 | **hermes L3 探针实证**：`~/.hermes/.skills_prompt_snapshot.json` 可读性验证（快照 staleness 按 mtime 标注） | proposal-dsh §4.7 | v3 §2.5 留有"可查询运行时 catalog"的口子但未列具体探针；这是第一个具体候选，属 O5 实施细节 |

## 五、对 v3 的零缺陷声明

逐项对照后，未发现 v3 的实质缺陷（逻辑矛盾、机制错误、不可执行条款）。
两份工人方案的独立勘察数据（827 插件 SKILL.md、hermes 62、ego 双跳链等）
与 v3 迁移节记录一致，无需修正。

## 六、处理建议

- C1–C5：低风险纯增益，建议 v1.1 直接吸收进 skillctl 契约；
- C6：需先仲裁与 M14 的边界（建议：用户一次性授权后，repair 的确定性子集可自动，
  实体级操作永不自动）；
- C7：并入 O5 实施清单；
- 全部候选不进冻结文本，待用户对 v2 三项决策拍板后再排期。
