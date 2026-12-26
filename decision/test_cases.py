#!/usr/bin/env python3
"""
M4 测试用例：五类审批任务的规则库 × 场景矩阵。

每个用例：(任务类型, 任务数据, 期望结果, 说明)
期望结果：
  - "sat"    → 规则可满足（存在合规审批分配）
  - "unsat"  → 规则不可满足（违规或约束过严）
  - "min:N"  → 最小审批人数为 N
"""

# ---------- 测试数据 ----------

# AMLD：反洗钱尽职调查（minApprovers 2 + SoD）
AMLD_TASKS = {
    "amld_ok": {
        "id": 101, "applicant": {"id": 1, "name": "alice"}, "amount": 50000,
        "approvers": [{"id": 2, "name": "bob"}, {"id": 3, "name": "carol"}],
    },
    "amld_sod_violation": {
        "id": 102, "applicant": {"id": 1, "name": "alice"}, "amount": 50000,
        "approvers": [{"id": 1, "name": "alice"}, {"id": 3, "name": "carol"}],
    },
    "amld_too_few": {
        "id": 103, "applicant": {"id": 1, "name": "alice"}, "amount": 50000,
        "approvers": [{"id": 2, "name": "bob"}],
    },
    "amld_no_approvers": {
        "id": 104, "applicant": {"id": 1, "name": "alice"}, "amount": 50000,
        "approvers": [],
    },
}

# KYC：客户身份验证（minApprovers 1 + SoD）
KYC_TASKS = {
    "kyc_ok": {
        "id": 201, "applicant": {"id": 1, "name": "alice"}, "amount": 5000,
        "approvers": [{"id": 2, "name": "bob"}],
    },
    "kyc_sod_violation": {
        "id": 202, "applicant": {"id": 1, "name": "alice"}, "amount": 5000,
        "approvers": [{"id": 1, "name": "alice"}],
    },
    "kyc_no_approvers": {
        "id": 203, "applicant": {"id": 1, "name": "alice"}, "amount": 5000,
        "approvers": [],
    },
}

# POA：地址证明验证（仅 SoD）
POA_TASKS = {
    "poa_ok": {
        "id": 301, "applicant": {"id": 1, "name": "alice"}, "amount": 8000,
        "approvers": [{"id": 2, "name": "bob"}],
    },
    "poa_sod_violation": {
        "id": 302, "applicant": {"id": 1, "name": "alice"}, "amount": 8000,
        "approvers": [{"id": 1, "name": "alice"}],
    },
    "poa_no_approvers": {
        "id": 303, "applicant": {"id": 1, "name": "alice"}, "amount": 8000,
        "approvers": [],
    },
}

# Fraud：欺诈行为审核（minApprovers 1 + SoD）
FRAUD_TASKS = {
    "fraud_ok": {
        "id": 401, "applicant": {"id": 1, "name": "alice"}, "amount": 20000,
        "approvers": [{"id": 2, "name": "bob"}, {"id": 3, "name": "carol"}],
    },
    "fraud_sod_violation": {
        "id": 402, "applicant": {"id": 1, "name": "alice"}, "amount": 20000,
        "approvers": [{"id": 1, "name": "alice"}, {"id": 2, "name": "bob"}],
    },
}

# Credit：信用额度审批（minApprovers 2 + SoD）
CREDIT_TASKS = {
    "credit_ok": {
        "id": 501, "applicant": {"id": 1, "name": "alice"}, "amount": 100000,
        "approvers": [{"id": 2, "name": "bob"}, {"id": 3, "name": "carol"}, {"id": 4, "name": "dave"}],
    },
    "credit_sod_violation": {
        "id": 502, "applicant": {"id": 1, "name": "alice"}, "amount": 100000,
        "approvers": [{"id": 1, "name": "alice"}, {"id": 2, "name": "bob"}],
    },
    "credit_too_few": {
        "id": 503, "applicant": {"id": 1, "name": "alice"}, "amount": 100000,
        "approvers": [{"id": 2, "name": "bob"}],
    },
}

# ---------- 规则库（与 Lean TaskTypes.lean 一致） ----------

RULE_LIBS = {
    "AMLD": [{"kind": "minApprovers", "n": 2}, {"kind": "separationOfDuty"}],
    "KYC": [{"kind": "minApprovers", "n": 1}, {"kind": "separationOfDuty"}],
    "POA": [{"kind": "separationOfDuty"}],
    "Fraud": [{"kind": "minApprovers", "n": 1}, {"kind": "separationOfDuty"}],
    "Credit": [{"kind": "minApprovers", "n": 2}, {"kind": "separationOfDuty"}],
}

# ---------- 测试用例矩阵 ----------
# (类型, 任务key, 任务数据, 期望, 说明)

TEST_CASES = [
    # AMLD
    ("AMLD", "amld_ok", AMLD_TASKS["amld_ok"], "sat", "AMLD 合规：2 名审批人，无自批"),
    ("AMLD", "amld_sod_violation", AMLD_TASKS["amld_sod_violation"], "unsat", "AMLD 自批违规"),
    ("AMLD", "amld_too_few", AMLD_TASKS["amld_too_few"], "unsat", "AMLD 审批人不足（1 < 2）"),
    ("AMLD", "amld_no_approvers", AMLD_TASKS["amld_no_approvers"], "unsat", "AMLD 无审批人"),
    # KYC
    ("KYC", "kyc_ok", KYC_TASKS["kyc_ok"], "sat", "KYC 合规：1 名审批人"),
    ("KYC", "kyc_sod_violation", KYC_TASKS["kyc_sod_violation"], "unsat", "KYC 自批违规"),
    ("KYC", "kyc_no_approvers", KYC_TASKS["kyc_no_approvers"], "unsat", "KYC 无审批人"),
    # POA
    ("POA", "poa_ok", POA_TASKS["poa_ok"], "sat", "POA 合规：无自批"),
    ("POA", "poa_sod_violation", POA_TASKS["poa_sod_violation"], "unsat", "POA 自批违规"),
    ("POA", "poa_no_approvers", POA_TASKS["poa_no_approvers"], "sat", "POA 无审批人但无 minApprovers，SoD  vacuously 满足"),
    # Fraud
    ("Fraud", "fraud_ok", FRAUD_TASKS["fraud_ok"], "sat", "Fraud 合规"),
    ("Fraud", "fraud_sod_violation", FRAUD_TASKS["fraud_sod_violation"], "unsat", "Fraud 自批违规"),
    # Credit
    ("Credit", "credit_ok", CREDIT_TASKS["credit_ok"], "sat", "Credit 合规：3 名审批人"),
    ("Credit", "credit_sod_violation", CREDIT_TASKS["credit_sod_violation"], "unsat", "Credit 自批违规"),
    ("Credit", "credit_too_few", CREDIT_TASKS["credit_too_few"], "unsat", "Credit 审批人不足"),
]

# 最小化审批人数用例：(类型, 任务key, 任务数据, 期望最小人数, 说明)
MIN_CASES = [
    ("AMLD", "amld_min", AMLD_TASKS["amld_ok"], 2, "AMLD 最小 2 人"),
    ("KYC", "kyc_min", KYC_TASKS["kyc_ok"], 1, "KYC 最小 1 人"),
    ("Credit", "credit_min", CREDIT_TASKS["credit_ok"], 2, "Credit 最小 2 人（虽有 3 人可选）"),
]