import ApprovalFormalization.SDL

open Deontic

/-!
# SDL 编码的验收测试（RED 阶段：定理陈述先行）

对应 LogiKEy `SDL.thy` 的性质：
- K 公理：O(β → γ) → (O β → O γ)
- D 公理（串行性）：O β → P β
- 对偶定义：P β := ¬O ¬β
-/

variable {M : KripkeModel} {β γ : M.W → Prop} {w : M.W}

-- T1: K 公理
theorem k_axiom (h : Obligation M (fun x => β x → γ x) w) :
    Obligation M β w → Obligation M γ w := by
  intro hb v hv
  exact h v hv (hb v hv)

-- T2: D 公理（义务蕴含允许，需串行性假设）
theorem d_axiom (hs : Serial M) (h : Obligation M β w) : Permission M β w := by
  intro hnot
  obtain ⟨v, hv⟩ := hs w
  exact hnot v hv (h v hv)

-- T3: 允许与义务的对偶关系（由定义即真）
theorem permitted_iff :
    Permission M β w ↔ ¬ Obligation M (fun x => ¬ β x) w := Iff.rfl

-- T4: 单调性（义务算子对命题蕴含单调）
theorem monotone (h : ∀ x, β x → γ x) (hb : Obligation M β w) :
    Obligation M γ w := by
  intro v hv
  exact h v (hb v hv)

-- T5: 必然性传递（若 β 在所有世界成立，则 O β）
theorem necessary_holds (h : ∀ x, β x) : Obligation M β w := by
  intro v _
  exact h v