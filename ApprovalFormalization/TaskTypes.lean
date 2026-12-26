import ApprovalFormalization.Approval

/-!
# 真实任务类型规则库（L3 应用层）

五类人工审批任务的规则编码：
- AMLD：反洗钱尽职调查
- KYC：客户身份验证
- POA：地址证明验证
- Fraud：欺诈行为审核
- Credit：信用额度审批

每类任务用 `Rule` DSL 编码一组义务规则，供 SMT-LIB 导出与决策层使用。
-/

namespace Approval

/-- 规则库：一组义务规则 -/
abbrev RuleLib := List Rule

/-- AMLD：反洗钱尽职调查规则。
条件：金额 > 10000 时必须 ≥2 名审批人，且申请人不得自批 -/
def AMLDKycRules : RuleLib :=
  [ Rule.minApprovers 2
  , Rule.separationOfDuty ]

/-- KYC：客户身份验证规则。
条件：任何 KYC 任务都需 ≥1 名审批人，且不得自批 -/
def KYCRules : RuleLib :=
  [ Rule.minApprovers 1
  , Rule.separationOfDuty ]

/-- POA：地址证明验证规则。
条件：金额 > 5000 时不得自批 -/
def POARules : RuleLib :=
  [ Rule.separationOfDuty ]

/-- Fraud：欺诈行为审核规则。
条件：欺诈嫌疑任务需 ≥1 名审批人，不得自批 -/
def FraudRules : RuleLib :=
  [ Rule.minApprovers 1
  , Rule.separationOfDuty ]

/-- Credit：信用额度审批规则。
条件：金额 > 10000 时 ≥2 名审批人，不得自批 -/
def CreditRules : RuleLib :=
  [ Rule.minApprovers 2
  , Rule.separationOfDuty ]

/-- 所有规则库的枚举 -/
def allRuleLibs : List (String × RuleLib) :=
  [ ("AMLD", AMLDKycRules)
  , ("KYC", KYCRules)
  , ("POA", POARules)
  , ("Fraud", FraudRules)
  , ("Credit", CreditRules) ]

end Approval