#!/usr/bin/env python3
"""
M3 决策层：Z3 可行性查询、冲突检测、最小化审批人数。

用法：
  python3 z3_decision.py            # 运行全部测试
  python3 z3_decision.py --smt file.smt2  # 查询单个 SMT-LIB 文件
"""

import sys
import json
import z3


# ---------- 编码（与 Smllib.lean 保持一致） ----------

def encode_rules(rules, task):
    """把 Rule DSL 编码为 Z3 断言列表。与 Lean encodeRules 语义一致。"""
    asserts = []
    approver_ids = [a["id"] for a in task["approvers"]]
    applicant_id = task["applicant"]["id"]

    for rule in rules:
        kind = rule["kind"]
        if kind == "minApprovers":
            n = rule["n"]
            if not approver_ids:
                asserts.append(z3.BoolVal(False))  # 无人可批，minApprovers n>0 不可满足
            else:
                vs = [z3.Bool(f"a{aid}") for aid in approver_ids]
                asserts.append(sum(vs) >= n)
        elif kind == "separationOfDuty":
            if applicant_id in approver_ids:
                asserts.append(z3.BoolVal(False))  # SoD 违规 → 不可满足
            # 否则无约束
        elif kind == "approvalOrder":
            pass  # M4 深化
        elif kind == "conditional":
            pass  # M4 深化
    return asserts


# ---------- 决策查询 ----------

def feasibility(rules, task):
    """可行性查询：返回 (sat?, model or None)"""
    s = z3.Solver()
    s.set("model", True)
    for a in encode_rules(rules, task):
        s.add(a)
    r = s.check()
    if r == z3.sat:
        m = s.model()
        approver_ids = [a["id"] for a in task["approvers"]]
        model = {f"a{aid}": m.eval(z3.Bool(f"a{aid}"), True) for aid in approver_ids}
        return True, model
    return False, None


def conflict_core(rules, task):
    """冲突检测：返回 unsat core（矛盾规则列表）"""
    s = z3.Solver()
    s.set("unsat_core", True)
    asserts = encode_rules(rules, task)
    r = s.check(asserts)
    if r == z3.unsat:
        return [str(c) for c in s.unsat_core()]
    return None


def min_approvers(rules, task):
    """最小化审批人数：返回 (sat?, 最小人数, model)"""
    o = z3.Optimize()
    approver_ids = [a["id"] for a in task["approvers"]]
    vs = [z3.Bool(f"a{aid}") for aid in approver_ids]
    for a in encode_rules(rules, task):
        o.add(a)
    obj = o.minimize(sum(vs))
    r = o.check()
    if r == z3.sat:
        return True, o.lower(obj), o.upper(obj)
    return False, None, None


# ---------- 测试 ----------

def run_tests():
    results = []

    # 测试 1：AMLD 可行（minApprovers 2 + SoD 满足）
    amld_rules = [{"kind": "minApprovers", "n": 2}, {"kind": "separationOfDuty"}]
    amld_task = {
        "id": 1,
        "applicant": {"id": 1, "name": "alice"},
        "amount": 50000,
        "approvers": [{"id": 2, "name": "bob"}, {"id": 3, "name": "carol"}],
    }
    sat, model = feasibility(amld_rules, amld_task)
    results.append(("AMLD feasible", sat is True, f"model={model}"))

    # 测试 2：SoD 违规 → unsat
    sod_task = {
        "id": 2,
        "applicant": {"id": 1, "name": "alice"},
        "amount": 50000,
        "approvers": [{"id": 1, "name": "alice"}, {"id": 3, "name": "carol"}],
    }
    sat2, _ = feasibility(amld_rules, sod_task)
    results.append(("SoD violation unsat", sat2 is False, ""))

    # 测试 3：冲突核心检测
    core = conflict_core(amld_rules, sod_task)
    results.append(("conflict core found", core is not None, f"core={core}"))

    # 测试 4：最小化审批人数
    ok, lo, hi = min_approvers(amld_rules, amld_task)
    results.append(("min approvers = 2", ok and lo == 2, f"lo={lo} hi={hi}"))

    # 测试 5：minApprovers 3 但只有 2 个审批人 → unsat
    strict_rules = [{"kind": "minApprovers", "n": 3}, {"kind": "separationOfDuty"}]
    sat3, _ = feasibility(strict_rules, amld_task)
    results.append(("minApprovers 3 unsat", sat3 is False, ""))

    # 测试 6：minApprovers 1 可行
    one_rules = [{"kind": "minApprovers", "n": 1}, {"kind": "separationOfDuty"}]
    sat4, model4 = feasibility(one_rules, amld_task)
    results.append(("minApprovers 1 feasible", sat4 is True, f"model={model4}"))

    # 汇总
    passed = sum(1 for _, ok, _ in results if ok)
    total = len(results)
    print(f"\n=== Z3 决策层测试：{passed}/{total} 通过 ===")
    for name, ok, info in results:
        mark = "✓" if ok else "✗"
        print(f"  {mark} {name} {info}")
    return passed == total


if __name__ == "__main__":
    if "--smt" in sys.argv:
        idx = sys.argv.index("--smt")
        path = sys.argv[idx + 1]
        with open(path) as f:
            script = f.read()
        s = z3.Solver()
        s.from_string(script)
        print("check-sat:", s.check())
    else:
        ok = run_tests()
        sys.exit(0 if ok else 1)