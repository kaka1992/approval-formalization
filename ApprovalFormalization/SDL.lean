/-!
# 标准义务逻辑（SDL）的 Lean 4 编码

语义模型：Kripke 模型 M = (W, R, V)，其中
- W：世界类型
- R：世界间的可达关系（accessibility）
- V：命题赋值

义务算子 O 的语义（Kripke 语义）：
  M, w ⊨ O β  当且仅当  对所有 v，若 R w v，则 M, v ⊨ β

允许算子 P 由对偶定义：
  P β := ¬ O ¬ β

参照：LogiKEy `SDL.thy`（Benzmüller et al. 2020）中 SDL 在 HOL 中的
浅层语义嵌入（SSE）：一元 deontic 算子 + D 公理对应可达关系的串行性。
-/

namespace Deontic

/-- Kripke 模型：世界类型 W，可达关系 R，命题赋值 V -/
structure KripkeModel where
  W : Type
  R : W → W → Prop
  V : W → Prop

/-- 义务算子 O：β 在 w 处义务成立，当且仅当所有 R-可达世界都满足 β -/
def Obligation (M : KripkeModel) (β : M.W → Prop) (w : M.W) : Prop :=
  ∀ v, M.R w v → β v

/-- 允许算子 P：对偶定义 P β := ¬ O ¬ β -/
def Permission (M : KripkeModel) (β : M.W → Prop) (w : M.W) : Prop :=
  ¬ Obligation M (fun v => ¬ β v) w

/-- 串行性：每个世界至少可达一个世界（D 公理的语义对应） -/
def Serial (M : KripkeModel) : Prop :=
  ∀ w, ∃ v, M.R w v

end Deontic