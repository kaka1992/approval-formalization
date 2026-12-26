import ApprovalFormalization.Approval
import ApprovalFormalization.TaskTypes

/-!
# SMT-LIB 导出层（L4 决策接口）

把 L2 领域模型（Task + RuleLib）编码为 SMT-LIB2 文本，
交给 Z3 做可行性查询、冲突检测与优化。

编码方案：
- 每个审批人 a ∈ t.approvers 编码为布尔变量 `a<id>`（true = 已审批）
- separationOfDuty → 申请人自批时 (assert false)，否则无约束
- minApprovers n → ite 布尔求和 ≥ n
- approvalOrder first second → 时间步变量 t<id>，first 早于 second
- conditional → 可判定子集：通过 RuleCondData 携带编码信息
-/

namespace Approval

/-- 提取任务中的审批人 id 列表 -/
def approverIds (t : Task) : List Nat := t.approvers.map (fun a => a.id)

/-- conditional 规则的可编码数据。
由于 Lean 函数（Task → Prop）无法内省为 SMT 表达式，
可编码的 conditional 规则用此结构携带编码所需信息：
- amountThreshold N：金额阈值条件（amount > N）
- countConstraint M：人数约束结论（approvers.length ≥ M） -/
inductive RuleCondData
  /-- 金额阈值条件 -/
  | amountThreshold (n : Nat)
  /-- 人数约束结论 -/
  | countConstraint (m : Nat)

/-- 从 Rule 中提取 conditional 的可编码数据。
标准形态：cond = (fun t => t.amount > N)，pred = (fun t => t.approvers.length ≥ M)。
由于函数无法内省，此处通过 Rule 的构造方式识别：
如果 Rule.conditional 的参数是标准形态的 lambda，无法直接匹配；
因此约定：调用方用 RuleCondData 显式提供编码信息，
或用 encodeConditionalWithData 直接编码。 -/
def extractCondData (r : Rule) : Option (RuleCondData × RuleCondData) :=
  match r with
  | Rule.conditional _cond _pred => none  -- 函数无法内省，返回 none
  | _ => none

/-- 编码 conditional 规则（带显式数据） -/
def encodeConditionalWithData (condData predData : RuleCondData) (t : Task) : String :=
  match condData, predData with
  | RuleCondData.amountThreshold n, RuleCondData.countConstraint m =>
      let vars := (approverIds t).map fun id => s!"(ite a{id} 1 0)"
      let sum := if vars.isEmpty then "0" else String.intercalate " " vars
      s!"(assert (=> (> amount {n}) (>= (+ {sum}) {m}))) ;; conditional: amount>{n} => ≥{m} approvers"
  | _, _ =>
      "(assert true) ;; conditional: unsupported combination"

/-- 谓词在审批人集合上的判定（可判定子集：id 相等）。
要求显式提供 DecidablePred 实例，用 decide 求值。 -/
def predSatisfyingIds (ids : List Nat) (pred : Agent → Prop) (h : DecidablePred pred) : List Nat :=
  ids.filter fun id => decide (pred { id := id, name := "" })

/-- 编码一条规则为 SMT-LIB 断言。 -/
def encodeRules (rules : RuleLib) (t : Task) : List String :=
  List.map (fun r : Rule =>
    match r with
    | Rule.minApprovers n =>
        let vars := approverIds t |>.map fun id => s!"(ite a{id} 1 0)"
        let sum := if vars.isEmpty then "0" else String.intercalate " " vars
        s!"(assert (>= (+ {sum}) {n}))"
    | Rule.separationOfDuty =>
        let applicantId := t.applicant.id
        if (approverIds t).contains applicantId then
          "(assert false) ;; SoD violation: applicant self-approves"
        else
          "(assert true) ;; SoD satisfied: applicant not among approvers"
    | Rule.approvalOrder _first _second =>
        "(assert true) ;; approvalOrder: use encodeApprovalOrder for decodable predicates"
    | Rule.conditional _cond _pred =>
        "(assert true) ;; conditional: use encodeConditionalWithData for encodable form"
  ) rules

/-- approvalOrder 的显式可判定编码。
调用方提供 first/second 谓词及其 DecidablePred 实例。 -/
def encodeApprovalOrder (first second : Agent → Prop)
    [DecidablePred first] [DecidablePred second] (t : Task) : String :=
  let firstIds := predSatisfyingIds (approverIds t) first (fun _ => inferInstance)
  let secondIds := predSatisfyingIds (approverIds t) second (fun _ => inferInstance)
  match firstIds, secondIds with
  | [f], [s] => s!"(assert (< t{f} t{s})) ;; approvalOrder: first(id={f}) before second(id={s})"
  | _, _ => "(assert true) ;; approvalOrder: no unique first/second pair"

/-- 生成 declare-const 声明。
approvalOrder 规则需要时间步变量 t<id>（Int 类型）。 -/
def encodeDecls (rules : RuleLib) (t : Task) : List String :=
  let boolDecls := (approverIds t).map fun id => s!"(declare-const a{id} Bool)"
  let needsTime := rules.any fun r =>
    match r with
    | Rule.approvalOrder _ _ => true
    | _ => false
  let timeDecls := if needsTime then
    (approverIds t).map fun id => s!"(declare-const t{id} Int)"
  else []
  boolDecls ++ timeDecls

/-- 完整 SMT-LIB2 脚本。 -/
def exportSMT (rules : RuleLib) (t : Task) : String :=
  let header := "(set-option :produce-models true)\n" ++
                "(set-logic QF_LIA)\n"
  let decls := String.intercalate "\n" (encodeDecls rules t)
  let asserts := String.intercalate "\n" (encodeRules rules t)
  header ++ decls ++ "\n" ++ asserts ++ "\n(check-sat)\n"

end Approval