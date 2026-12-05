# Live-defense prep (read before the session — not part of the graded submission)

You will be asked to change constraints live. Know these cold.

## 60-second pitch
"Bond pricing is conventions plus numerical trust. I built the whole engine on 40-digit Decimal with one trapping context, so results are bit-reproducible; schedules are generated backwards from maturity so the 31st never drifts; yields are solved with Newton inside a bisection bracket so convergence is guaranteed; and every claim is backed by an invariant test."

## Likely questions
1. **Why Decimal, not float?** Reproducibility and auditability; float64 differs by ≤2e-12 (INV8) but sums are order-sensitive. Cost: ~80× slower kernel → the two-tier remediation in §7.
2. **Why bracketed Newton?** P(y) is strictly decreasing/convex for y > −m. Newton alone can overshoot below −m; the bracket makes failure impossible. Typical ~7 evals.
3. **Dirty vs clean?** Dirty = Σ cash flows discounted; clean = dirty − accrued. Accrued uses the bond's day count over the *current period*.
4. **Why a different formula in the last period?** Money-market convention: simple interest, `P = a/(1+w·y/m)`; equals the compound formula at w=1.
5. **ACT/ACT ICMA vs ISDA?** ICMA measures against the actual coupon period (needs frequency); ISDA splits by calendar year.
6. **30/360 US end-of-month rule?** See `conventions.py`; tests in `tests/test_daycount.py`.
7. **Why backward schedule generation?** Iterating forward from the 31st gives 31→30→28→28. Anchoring each date to maturity avoids drift.
8. **Why key bootstrap pillars on pay date?** Regression #2 in the audit log.
9. **Define DV01 and convexity.** DV01 = ModDur × dirty × 1bp. Convexity = d²P/dy² / P. Both analytic.
10. **How is "elasticity" defined here?** Constant-elasticity demand, OLS in logs, bootstrap CI. Semi-elasticity wrt yield = −ε·ModDur. Be ready to say this is an interpretation of the brief and to discuss alternatives (order-book depth, auction bid curves).
11. **What breaks at 10×?** Decimal CPU + pickling. Fix: float64/NumPy/Rust tier, Decimal only to book.
12. **Modified constraint examples:** add a new day count (add enum + branch in `year_fraction`, add golden test); ex-coupon period (adjust `_state` accrued to negative inside ex-period); step-up coupons (coupon per cash flow in `cashflows`); yield frequency change (`yield_frequency` field).

## Before you submit
- Fill in roll number, repo URL, and commit hash in `SUBMISSION.md`.
- Run `make test && make run` on a clean clone; run `make docker-run` once on a machine with Docker (not verified in the build environment).
- Edit the AI audit log so it reflects *your* real experience; reviewers will ask about it.
- Do not push after Sunday 5:00 PM IST.
