import ApprovalFormalization.Approval

open Approval

/-!
# 审批领域模型验收测试

验证 Rule DSL 与 Satisfied 语义对真实审批规则的表达力。
-/

-- 测试用主体与任务
def alice : Agent := { id := 1, name := "Alice" }
def bob : Agent := { id := 2, name := "Bob" }
def carol : Agent := { id := 3, name := "Carol" }

def t1 : Task :=
  { id := 100, applicant := alice, amount := 50000,
    state := .pending, approvers := [bob, carol] }

def t2 : Task :=
  { id := 101, applicant := alice, amount := 5000,
    state := .approved, approvers := [alice] }  -- 自批，违反 SoD

-- A1: 职责分离规则禁止申请人自批（t2 违反 SoD，故 Satisfied 导致矛盾）
theorem sod_violation (h : Satisfied Rule.separationOfDuty t2) : False := by
  simp [Satisfied, t2] at h

-- A2: 职责分离规则在合规任务上成立
theorem sod_ok : Satisfied Rule.separationOfDuty t1 := by
  simp [Satisfied, t1]
  exact ⟨fun h => absurd h (by decide), fun h => absurd h (by decide)⟩

-- A3: 最少审批人数规则（t1 有两名审批人，满足 ≥2）
theorem min_approvers_ok : Satisfied (Rule.minApprovers 2) t1 := by
  simp [Satisfied, t1]

-- A4: 条件义务规则：金额超阈值时审批人数必须 ≥2
def thresholdRule : Rule :=
  Rule.conditional (fun t => t.amount > 10000)
                   (fun t => t.approvers.length ≥ 2)

theorem threshold_rule : Satisfied thresholdRule t1 := by
  simp [Satisfied, thresholdRule, t1]

-- A5: 审批顺序规则：初审（id=2）与终审（id=3）由不同人担任
theorem order_rule_ok :
    Satisfied (Rule.approvalOrder (fun a => a.id = 2) (fun a => a.id = 3)) t1 := by
  simp [Satisfied, t1]
  constructor
  · intro h h3
    -- h : bob.id = 2, h3 : bob.id = 3 ⇒ 2 = 3，矛盾
    exact absurd (h.symm.trans h3) (by decide)
  · intro h h3
    -- h : carol.id = 2, h3 : carol.id = 3 ⇒ 2 = 3，矛盾
    exact absurd (h.symm.trans h3) (by decide)

-- A6: 审批顺序规则在违规任务上失败（同一人既初审又终审）
def t3 : Task :=
  { id := 102, applicant := alice, amount := 100,
    state := .approved, approvers := [bob] }

theorem order_rule_violated (h :
    Satisfied (Rule.approvalOrder (fun a => a.id = 2) (fun a => a.id = 2)) t3) :
    False := by
  simp [Satisfied, t3] at h
  -- simp 后 h 为 ¬(bob.id = 2)，但 bob.id = 2 为真，矛盾
  exact h (by decide)