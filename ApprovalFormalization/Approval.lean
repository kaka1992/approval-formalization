/-!
# 审批任务领域模型（L2 领域层）

将审批任务的形式要素编码为 Lean 结构：
- Agent：审批主体（人/角色）
- Task：待审批任务（含申请人、金额等属性）
- ApprovalState：审批状态（待审/已批/拒绝）
- Rule：规则 DSL（义务规则的归纳定义）
- Satisfied：规则在任务状态下的满足语义
-/

namespace Approval

/-- 审批主体 -/
structure Agent where
  id : Nat
  name : String
  deriving DecidableEq, Repr

/-- 审批状态 -/
inductive ApprovalState
  | pending   -- 待审
  | approved  -- 已批准
  | rejected  -- 已拒绝
  deriving DecidableEq, Repr

/-- 审批任务 -/
structure Task where
  id : Nat
  applicant : Agent
  amount : Nat          -- 金额（用于阈值规则）
  state : ApprovalState
  approvers : List Agent -- 已审批人列表
  deriving Repr

/-- 规则 DSL：义务规则的归纳定义。
每条规则是"在条件 cond 下，任务必须满足 predicate"的义务。 -/
inductive Rule
  /-- 条件义务：cond 成立时 predicate 必须成立 -/
  | conditional (cond : Task → Prop) (predicate : Task → Prop)
  /-- 职责分离：申请人不得审批自己的任务 -/
  | separationOfDuty
  /-- 最少审批人数 -/
  | minApprovers (n : Nat)
  /-- 审批顺序：初审必须在终审之前 -/
  | approvalOrder (first : Agent → Prop) (second : Agent → Prop)

/-- 规则满足语义：任务 t 满足规则 r -/
def Satisfied (r : Rule) (t : Task) : Prop :=
  match r with
  | Rule.conditional cond pred => cond t → pred t
  | Rule.separationOfDuty => t.applicant ∉ t.approvers
  | Rule.minApprovers n => t.approvers.length ≥ n
  | Rule.approvalOrder first second =>
      ∀ a ∈ t.approvers, first a → ¬ second a

end Approval