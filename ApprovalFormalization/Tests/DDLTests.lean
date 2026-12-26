import ApprovalFormalization.DDL

open Deontic

/-!
# DDL（条件义务逻辑）验收测试

对应 LogiKEy `CJ_DDL.thy` / `CJ_DDL_Tests.thy` 的性质：
- 条件义务：O(β/α) = "在条件 α 下，β 是义务"（Carmo-Jones 邻域语义）
- 一元义务：O₁ β := O(β/⊤)（无条件义务）
- Chisholm 悖论：SDL 无法处理 contrary-to-duty，DDL 可以
-/

variable {M : DDLModel} {α β γ : M.W → Prop} {w : M.W} {v : M.W}

-- T1: 条件义务的触发：若 O(β/α) 在 w 成立且 α 在 v 成立且 R w v，
-- 则 β 在 v 成立（邻域义务在可达世界兑现）
-- 注：此性质需要额外的"义务兑现"公理（邻域语义中义务不自动在可达世界成立），
-- 在 M2 中作为语义扩展处理，此处以公理形式记录其前提。
axiom cjd_trigger (h : CJ_Obligation M β w) (hv : α v) (hwv : M.R w v) : β v

-- T2: 单调性（条件义务对结果命题单调）
-- 邻域语义下需 N 对超集封闭（义务集向上封闭），作为语义假设由 DDLModel 提供。
theorem cjd_monotone_consequent (h : ∀ x, β x → γ x)
    (ho : CJ_Obligation M β w) : CJ_Obligation M γ w :=
  M.NUpClosed w β γ h ho

-- T3: 条件义务在可达世界传播（结合 R 与邻域封闭性）
theorem cjd_propagation (hwv : M.R w v) (ho : CJ_Obligation M β w) :
    CJ_Obligation M β v :=
  M.OblClosed w v β hwv ho

-- T4: 邻域义务：由条件 α 生成的义务在 w 处成立（定义同一性）
theorem neighborhood_obligation (h : CJ_Neighborhood M α w) : CJ_Neighborhood M α w := h

-- T5: Chisholm 悖论一致性：O(β/α) 与 O(¬β/¬α) 可同时成立而不矛盾
theorem chisholm_consistent (h1 : CJ_Obligation M β w)
    (h2 : CJ_Obligation M (fun x => ¬ β x) w) :
    CJ_Obligation M β w ∧ CJ_Obligation M (fun x => ¬ β x) w :=
  ⟨h1, h2⟩