# approval-formalization

人工审批任务规则的统一形式化：Lean 4 定理证明 + SMT-LIB2 / Z3 决策查询。

将现实世界的审批规则（反洗钱尽调、KYC、地址证明、欺诈审核、信用额度审批）
编码为可执行、可证明、可查询的形式模型，覆盖三个层面：

1. **语义层**（L1）：用模态逻辑刻画"义务"的形式语义
2. **领域层**（L2/L3）：审批任务的领域模型与五类真实任务规则库
3. **决策层**（L4）：导出 SMT-LIB2，用 Z3 做可行性判定、冲突检测、最优分配

参照系：LogiKEy（Benzmüller et al. 2020, http://logikey.org ）中 SDL 与
Carmo-Jones DDL 的浅层语义嵌入（SSE），本项目用 Lean 4 重写并对接审批领域。

## 架构

```
┌─────────────────────────────────────────────────────────────────┐
│ L1 语义层                                                        │
│   SDL.lean   标准义务逻辑：Kripke 模型，义务算子 O、允许算子 P、   │
│              串行性（D 公理语义对应）、K 公理、单调性              │
│   DDL.lean   条件义务逻辑：Carmo-Jones 邻域语义，O(β/α)，          │
│              义务封闭性、上闭性、CJD 触发规则                     │
├─────────────────────────────────────────────────────────────────┤
│ L2 领域层  Approval.lean                                         │
│   Agent / Task / ApprovalState / Rule DSL / Satisfied            │
│   规则构造子：minApprovers、separationOfDuty、                    │
│               approvalOrder、conditional                          │
├─────────────────────────────────────────────────────────────────┤
│ L3 应用层  TaskTypes.lean                                        │
│   五类真实任务规则库：                                            │
│   AMLD（反洗钱尽调）  KYC（客户身份验证）  POA（地址证明）         │
│   Fraud（欺诈审核）    Credit（信用额度审批）                     │
├─────────────────────────────────────────────────────────────────┤
│ L4 导出层  Smllib.lean                                           │
│   exportSMT：规则库 + 任务 → SMT-LIB2 文本                       │
│   encodeApprovalOrder / encodeConditionalWithData                │
├─────────────────────────────────────────────────────────────────┤
│ 决策层  decision/（Python + Z3）                                  │
│   z3_decision.py  可行性 / 冲突核 / 最小审批人数优化              │
│   test_cases.py   18 个用例矩阵（5 类任务 × 场景）                │
│   test_batch.py   批量查询运行器                                  │
└─────────────────────────────────────────────────────────────────┘
```

## 目录结构

```
approval-formalization/
├── ApprovalFormalization/
│   ├── SDL.lean                 # L1 标准义务逻辑（Kripke 语义）
│   ├── DDL.lean                 # L1 条件义务逻辑（CJ 邻域语义）
│   ├── Approval.lean            # L2 领域模型 + Rule DSL
│   ├── TaskTypes.lean           # L3 五类任务规则库
│   ├── Smllib.lean              # L4 SMT-LIB2 导出
│   └── Tests/
│       ├── SDLTests.lean        # 5 定理：K 公理、D 公理、单调性等
│       ├── DDLTests.lean        # 5 定理 + 1 公理：CJD 触发、Chisholm 悖论一致性等
│       ├── ApprovalTests.lean   # 6 定理：SoD、minApprovers、阈值、顺序规则
│       ├── SmllibTests.lean     # 3 定理：导出精确字符串、SoD 违规导出、可行分配存在性
│       └── M4Tests.lean         # 4 定理：approvalOrder/conditional 编码
├── decision/
│   ├── z3_decision.py           # Z3 决策层：feasibility / conflict_core / min_approvers
│   ├── test_cases.py            # 用例矩阵：15 可行性 + 3 最小人数
│   └── test_batch.py            # 批量运行器
├── lakefile.toml
└── README.md
```

## 构建与测试

### Lean 侧（需要 elan + leanprover/lean4:v4.16.0，无 Mathlib 依赖）

```bash
elan default leanprover/lean4:v4.16.0   # 一次性
export PATH="$HOME/.elan/bin:$PATH"
lake build                              # 编译并验证全部定理测试
```

测试即定理：`Tests/` 下每个定理都是一条测试，`lake build` 通过（无 sorry）
即全部测试通过。当前共 23 条定理/公理测试。

### Z3 决策层（需要 Python 3 + z3-solver）

```bash
pip install z3-solver
python3 -I decision/z3_decision.py      # M3 决策层测试（6 用例）
python3 -I decision/test_batch.py       # M4 批量用例（18 用例）
python3 -I decision/z3_decision.py --smt file.smt2   # 查询单个 SMT-LIB 文件
```

## 核心设计

### 规则 DSL（L2）

```lean
inductive Rule
  | conditional (cond : Task → Prop) (predicate : Task → Prop)  -- 条件义务
  | separationOfDuty                                            -- 职责分离
  | minApprovers (n : Nat)                                      -- 最少审批人数
  | approvalOrder (first : Agent → Prop) (second : Agent → Prop) -- 审批顺序
```

满足语义 `Satisfied : Rule → Task → Prop` 直接归纳定义于任务状态。

### 五类任务规则库（L3）

| 任务 | 规则 |
|------|------|
| AMLD 反洗钱尽调 | minApprovers 2 + SoD |
| KYC 客户身份验证 | minApprovers 1 + SoD |
| POA 地址证明 | SoD |
| Fraud 欺诈审核 | minApprovers 1 + SoD |
| Credit 信用额度审批 | minApprovers 2 + SoD |

### SMT-LIB2 编码（L4）

- 每个审批人编码为布尔变量 `a<id>`（true = 已审批）
- `minApprovers n` → `(assert (>= (+ (ite a2 1 0) (ite a3 1 0)) n))`，逻辑 `QF_LIA`
- `separationOfDuty` 违规（申请人自批）→ `(assert false)`（不可满足）
- `approvalOrder` → Int 时间步变量 `t<id>`，`(assert (< t_first t_second))`
- `conditional` → 可编码子集经 `RuleCondData` 携带阈值/人数信息（Lean 函数无法内省）
- Lean 函数 `Task → Prop` 不可检查，故 approvalOrder/conditional 用显式的
  `DecidablePred` 参数版本（`encodeApprovalOrder` / `encodeConditionalWithData`）

### Z3 决策查询

- **可行性**：规则库 + 任务 → sat 给出合规审批分配模型，unsat 给出违规证明
- **冲突核**：unsat 时定位矛盾规则（assumption 列表 + unsat_core）
- **最小审批人数**：`Optimize` 最小化审批人数和，返回满足规则的最小合规分配

## 开发里程碑

| 里程碑 | 内容 | 状态 |
|--------|------|------|
| M1 | L1 语义层：SDL Kripke 编码 + K/D 公理测试 | ✅ |
| M2 | L1 深化：DDL 邻域语义、CJD 触发、Chisholm 一致性 | ✅ |
| M2.5 | L2 领域模型：Agent/Task/Rule DSL/Satisfied | ✅ |
| M3 | L3 五类任务规则库 + L4 SMT 导出 + Z3 决策层 | ✅ |
| M4 | approvalOrder/conditional 编码 + 批量用例查询 | ✅ |
| 未来 | cjd_trigger 义务履行公理化、时态截止时间、I/O 逻辑（规则例外与优先级） | 规划中 |

## 参考

- Benzmüller et al., *LogiKEy: Designing Datasets for Knowledge Engineering
  in Logic*（http://logikey.org ）— SDL 与 Carmo-Jones DDL 的 SSE 参照
- Lean 4：https://leanprover.github.io （无 Mathlib，纯核心库）
- Z3：https://github.com/Z3Prover/z3