/-!
# 条件义务逻辑（Dyadic Deontic Logic, DDL）的 Lean 4 编码

语义：Carmo-Jones 邻域语义的简化编码。
模型 M = (W, R, N)，其中：
- W：世界类型
- R：可达关系（世界间转移）
- N：W → Prop → Prop，邻域义务函数：N w β 表示"在 w 处 β 是义务"

一元义务 O₁ 与条件义务 O(β/α) 在 CJ_Obligation 中统一为
"N w β"——条件 α 由邻域结构的构造体现（CJ_Neighborhood）。

参照：LogiKEy `CJ_DDL.thy`（Benzmüller et al. 2020）中 Carmo-Jones DDL
在 HOL 中的浅层语义嵌入（SSE）。
-/

namespace Deontic

/-- DDL 模型：世界、可达关系、邻域义务函数。
`OblClosed`：邻域义务在可达世界中封闭（R w v 且 N w β ⇒ N v β），
对应 Carmo-Jones 语义中义务传播的结构性假设。
`NUpClosed`：邻域义务对命题蕴含向上封闭（β ⇒ γ 且 N w β ⇒ N w γ），
对应义务集的上闭性（standard deontic logic 的 K 性质在邻域语义的对应）。 -/
structure DDLModel where
  W : Type
  R : W → W → Prop
  N : W → (W → Prop) → Prop
  OblClosed : ∀ w v β, R w v → N w β → N v β
  NUpClosed : ∀ w β γ, (∀ x, β x → γ x) → N w β → N w γ

/-- 命题 α 的外延：⟦α⟧（谓词即其外延的指示函数） -/
def extension {W : Type} (α : W → Prop) : W → Prop := α

/-- 条件义务算子 O(β/α)：β 是义务，当且仅当 β 在 w 的邻域中。
条件 α 通过邻域构造体现（见 CJ_Neighborhood）。 -/
def CJ_Obligation (M : DDLModel) (β : M.W → Prop) (w : M.W) : Prop :=
  M.N w β

/-- 由条件 α 生成的邻域义务：在 w 处，α 本身构成义务 -/
def CJ_Neighborhood (M : DDLModel) (α : M.W → Prop) (w : M.W) : Prop :=
  M.N w α

end Deontic