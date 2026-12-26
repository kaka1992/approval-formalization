import ApprovalFormalization.Smllib
import ApprovalFormalization.TaskTypes
import ApprovalFormalization.Approval

/-!
# M4 语义深化测试

1. approvalOrder 的显式可判定编码（encodeApprovalOrder）
2. conditional 规则的可编码数据（RuleCondData + encodeConditionalWithData）
-/

open Approval

namespace M4Tests

/-- 测试数据：bob(id=2) 初审，carol(id=3) 终审 -/
def orderTask : Task :=
  { id := 3
    applicant := { id := 1, name := "alice" }
    amount := 50000
    state := ApprovalState.pending
    approvers := [{ id := 2, name := "bob" }, { id := 3, name := "carol" }] }

/-- 测试 1：encodeApprovalOrder 编码包含时间步顺序约束 -/
theorem approvalOrder_encoded :
    encodeApprovalOrder (fun a => a.id = 2) (fun a => a.id = 3) orderTask
    = "(assert (< t2 t3)) ;; approvalOrder: first(id=2) before second(id=3)" := by
  rfl

/-- 测试 2：encodeApprovalOrder 无唯一 first/second 对时回退 -/
theorem approvalOrder_no_unique_pair :
    encodeApprovalOrder (fun _ => True) (fun _ => True) orderTask
    = "(assert true) ;; approvalOrder: no unique first/second pair" := by
  rfl

/-- 测试 3：encodeConditionalWithData 金额阈值 + 人数约束编码 -/
theorem conditional_data_encoded :
    encodeConditionalWithData (RuleCondData.amountThreshold 10000)
      (RuleCondData.countConstraint 2) orderTask
    = "(assert (=> (> amount 10000) (>= (+ (ite a2 1 0) (ite a3 1 0)) 2))) ;; conditional: amount>10000 => ≥2 approvers" := by
  rfl

/-- 测试 4：exportSMT 中 approvalOrder 使用占位（提示用 encodeApprovalOrder） -/
theorem exportSMT_approvalOrder_placeholder :
    exportSMT [Rule.approvalOrder (fun a => a.id = 2) (fun a => a.id = 3)] orderTask
    = "(set-option :produce-models true)\n" ++
      "(set-logic QF_LIA)\n" ++
      "(declare-const a2 Bool)\n" ++
      "(declare-const a3 Bool)\n" ++
      "(declare-const t2 Int)\n" ++
      "(declare-const t3 Int)\n" ++
      "(assert true) ;; approvalOrder: use encodeApprovalOrder for decodable predicates\n" ++
      "(check-sat)\n" := by
  rfl

end M4Tests