# yubi-bonds — High-Precision Bond Pricing Engine (Yubi Challenge, Problem 1)

Deterministic bond pricing in pure Python (standard library only, 40-digit `Decimal`): term-sheet conventions, price/yield, accrued interest, analytic risk, curve bootstrapping, z-spreads, price elasticity of demand, and fault-isolated parallel batch pricing.

## One-command run (≈10 s)
```bash
make run          # or: make docker-run
```
Prints four sections (price→yield+risk, bootstrapped curve + z-spreads, demand elasticity, batch throughput) and writes `out/report.json` and a self-contained dashboard `out/report.html` (open in any browser: results tables, curve, z-spreads, and an interactive price-yield explorer).

```bash
make test         # 113 tests: unit, edge-case, invariant, regression (~20 s)
make bench        # reproducible benchmarks -> bench/results.json (~45 s)
python -m yubi_bonds price --bond SYN-GS-2033 --settle 2026-12-04 --ytm 0.065 --cashflows
```
Requirements: Python 3.12–3.13. Runtime dependencies: none. Test dependency: `pytest==9.1.1` (see `requirements-lock.txt`). `PYTHONPATH=src` is set by the Makefile and the Dockerfile.

## Execution flow
```
JSON term sheets / quotes ──► marketdata (Decimal parse, per-row validation)
        │
        ▼
 bond.cashflows()  ◄── calendars (business-day rolls)  ◄── conventions (day counts, EOM)
        │  (cached by frozen Bond value)
        ▼
 pricing: _state → price_from_yield / yield_from_price (bracketed Newton) → PriceResult
        │                                   │
        ▼                                   ▼
 curve: bootstrap, z_spread          elasticity: fit_demand, clearing_yield
        │
        ▼
 batch.price_many (process pool, ordered, per-row PriceFailure) ──► cli / out/report.json
```

## Layout
| Path | Purpose |
|---|---|
| `src/yubi_bonds/numeric.py` | the one arithmetic context (prec 40, HALF_EVEN, trapping); floats rejected |
| `conventions.py`, `calendars.py` | day counts, EOM/add-months, business-day conventions |
| `bond.py` | immutable term sheet, backward schedule generation, stubs |
| `pricing.py` | price/yield/accrued/duration/convexity/DV01 |
| `curve.py`, `elasticity.py`, `batch.py` | curve + z-spread, demand model, parallel pricing |
| `floatref.py` | float64 baseline, benchmark/parity use only |
| `tests/` | invariants (INV1–10), golden values, regressions |
| `scripts/make_report.py` | renders the HTML dashboard |
| `bench/`, `scripts/`, `data/` | benchmarks, deterministic synthetic data generator, sample data |

## Scope and honesty notes
- Sample data is **synthetic** (`SYN-*`); the holiday file is illustrative, not an official exchange calendar.
- Not implemented: long first coupons, embedded options, floating-rate notes, ex-coupon periods.
- "Price elasticity of demand" is modelled as constant-elasticity demand for the bond (Q = A·P^ε), linked to rates risk through duration; see `SUBMISSION.md` §4.
- Benchmark numbers depend on the machine; the environment is recorded in `bench/results.json`.
