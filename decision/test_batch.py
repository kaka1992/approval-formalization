#!/usr/bin/env python3
"""
M4 批量测试：用 test_cases.py 的用例矩阵驱动 z3_decision.py 的决策查询。

覆盖五类任务（AMLD/KYC/POA/Fraud/Credit）：
  - 15 个可行性用例（期望 sat / unsat）
  - 3 个最小审批人数用例（期望最小人数）

用法：python3 test_batch.py
"""

import sys

# 导入测试用例与决策层
sys.path.insert(0, '/Users/chensong.cs/Workspace/claude/approval-formalization/decision')
from test_cases import TEST_CASES, MIN_CASES, RULE_LIBS
from z3_decision import feasibility, min_approvers


def run_batch():
    results = []

    # 可行性批量测试
    for typ, key, task, expected, desc in TEST_CASES:
        rules = RULE_LIBS[typ]
        sat, model = feasibility(rules, task)
        actual = "sat" if sat else "unsat"
        ok = actual == expected
        info = f"expected={expected} actual={actual} | {desc}"
        if ok and model is not None:
            info += f" | model={model}"
        results.append((f"{typ}/{key}", ok, info))

    # 最小化批量测试
    for typ, key, task, expected_min, desc in MIN_CASES:
        rules = RULE_LIBS[typ]
        sat, lo, hi = min_approvers(rules, task)
        actual = lo.as_long() if sat else None
        ok = sat and actual == expected_min
        results.append((f"{typ}/{key}-min", ok, f"expected_min={expected_min} actual={actual} | {desc}"))

    passed = sum(1 for _, ok, _ in results if ok)
    total = len(results)
    print(f"\n=== M4 批量测试：{passed}/{total} 通过 ===")
    for name, ok, info in results:
        mark = "✓" if ok else "✗"
        print(f"  {mark} {name}: {info}")
    return passed == total


if __name__ == "__main__":
    ok = run_batch()
    sys.exit(0 if ok else 1)