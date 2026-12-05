# Problem 1 – High-Precision Bond Pricing Engine

**Candidate Name:** Anmol Choudhary
**Institution & Roll Identifier:** Vellore Institute of Technology | 23BAI10825
**GitHub Repository Link:** https://github.com/anmol20c/yubi-challenge-bond-engine
**Target Commit Hash:** 8e2b6a5711c1aea36ad6df016de01398b059643d

## 1. Problem Definition
Turn a term sheet plus market data into price, yield, accrued interest, risk and demand sensitivity, deterministically and at volume. The hard part is conventions (day counts, business-day rolls, end-of-month, stubs) and numerical trust: identical input must give identical bits on any machine.

## 2. Solution Approach with Use-Case
Use-case: a desk needs yields, prices and DV01 for a book of quotes, a curve with credit spreads, and the paper the market absorbs at a price.
1. Load JSON; floats parse as `Decimal`, rows validated (bad rows quarantined, never silently priced).
2. `cashflows()` builds the schedule backwards from maturity (stubs, adjusted pay dates), cached per bond.
3. `price_from_yield` / `yield_from_price` return clean, dirty, accrued, Macaulay/modified duration, convexity, DV01.
4. `bootstrap` builds a discount curve from sovereigns; `z_spread` prices credits off it.
5. `fit_demand` estimates price elasticity with a bootstrap CI; `clearing_yield` converts "place N nominal" to price and yield.
6. `price_many` prices books in parallel with per-row fault isolation.

Trade-offs: **40-digit Decimal over float64** (about 80× slower kernel, but bit-reproducible; float64 kept as benchmark baseline only). **Analytic risk over bumping** (exact, one pass). **Constant-elasticity demand** (identifiable from tens of noisy bids, closed-form clearing price) over richer models.

## 3. User Interface Design
CLI plus a self-contained HTML dashboard (`out/report.html`, interactive price-yield explorer): `make run` prints four tables and writes `out/report.json`; `python -m yubi_bonds price --bond X --settle D --ytm|--clean V` for single bonds.

## 4. System Architecture & Technical Approach
Street convention per 100: `P = Σ aⱼ·v^(w+j)`, `v = 1/(1+y/m)`, `w` = fraction of current period left, `AI = coupon·elapsed/period`, clean = P − AI. Final coupon period uses `P = a/(1+w·y/m)` (continuous at w=1). Risk is closed-form. Yield solving is Newton safeguarded by a bisection bracket: P(y) is strictly decreasing and convex for y > −m, so convergence is guaranteed (about 7 evaluations).
Day counts: ACT/360, ACT/365F, 30/360 US, 30E/360, ACT/ACT ISDA and ICMA. Curve: log-linear discount factors. Elasticity: OLS on ln Q = a + ε ln P with seeded bootstrap; ∂lnQ/∂y = −ε·ModDur.
Frozen hashable `Bond` objects make schedule caching and multiprocessing safe. Standard library only.

## 5. Invariants, Concurrency & Edge Conditions
113 tests (`tests/test_invariants.py` and unit suites):
- Round trip price→yield→price ≤ 1e-24; clean + accrued = dirty with 0 ≤ AI ≤ coupon; price strictly decreasing in yield; duration, convexity > 0; price ≤ undiscounted cash flows.
- Independent of ambient Decimal context; bit-identical across processes and hash seeds; serial = parallel output; Decimal vs float64 within 1e-10; no float enters the money path; solver converges or raises cleanly; one bad row never poisons a batch.
- Parity with published Excel `PRICE`/`YIELD` examples (94.63436162) and an exact-rational oracle.

Adversarial cases: negative/extreme yields, yield at −m, settlement on coupon date, one day before maturity or on weekends, leap-day maturity, 31st-anchor drift, EOM, short first coupon, zero-coupon, 100-year bonds, unattainable prices, float inputs, non-business-day maturities in bootstrapping.

## 6. Empirical Benchmarks
Environment (`make bench`): Python 3.13, 2 vCPU container, Decimal precision 40, ROUND_HALF_EVEN, seeded random books across all conventions. Data is synthetic (`SYN-*`).
- price_from_yield: p50 103 µs, p95 246 µs, p99 465 µs. yield_from_price: p50 597 µs, p99 2.27 ms.
- Batch of 100k quotes: 8.3k/s serial, 11.2k/s on 2 workers; schedule cache 3.2×.
- Round-trip error over 1,500 cases: price ≤ 1.5e-26; curve bootstrap residual ≤ 1.3e-27.
- Decimal vs float64: max price difference 2.3e-12, zero disagreements at 8 dp.
- Elasticity 95% CI coverage over 75 synthetic sets: 97.3% (ε=−0.6), 92.0% (ε=−3.2).

## 7. Trade-Off Analysis & Scalability Limits
Exactness costs speed: pure-Python Decimal caps one core near 8k prices/s, and 2 workers give only 1.35–1.5× (pickling, start-up). At 10× volume the bottlenecks are the Decimal kernel and IPC. Remediation: two tiers, a vectorised float64 kernel for screening and Decimal re-pricing for booked trades, with the float-parity test as continuous monitor, plus shared-memory batching. Out of scope: long first coupons, embedded options, floaters.

## 8. AI Assistance Audit Log
Tools: Anthropic Claude (design, code, test drafts); pytest to verify every claim.
1. **Solver fell back to bisection on round yields.** The AI-drafted bracket probe landed exactly on the root, failing its strict-inequality test. Found via iteration counts; fix: accept a probe within tolerance as the root (`test_REGRESSION_round_number_yield`).
2. **Bootstrap keyed pillars on unadjusted maturity.** A Sunday maturity shifted an earlier bond's last-cash-flow discounting (residual ≈ 1e-4). Fix: key on adjusted pay date (`test_REGRESSION_bootstrap…`).
3. **Elasticity OLS exact-zero check.** Identical prices gave variance ≈ 1e-78, not 0, producing a garbage slope; replaced with a 1e-30 threshold.
