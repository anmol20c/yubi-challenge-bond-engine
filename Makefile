PY ?= python3
export PYTHONPATH := src

.PHONY: run test bench docker-run data sha

run:            ## one command: end-to-end evaluation on the sample data (~10 s), writes out/report.json
	$(PY) -m yubi_bonds demo
	$(PY) scripts/make_report.py

test:           ## full automated suite: unit, edge-case, invariant, regression (~20 s)
	$(PY) -m pytest

bench:          ## reproducible benchmarks -> bench/results.json (~1-2 min)
	$(PY) bench/run_bench.py

data:           ## regenerate the deterministic synthetic sample data
	$(PY) scripts/make_sample_data.py

docker-run:     ## same as `make run`, inside the pinned container
	docker build -t yubi-bonds . && docker run --rm yubi-bonds

sha:            ## the commit hash to paste into the submission email
	@git rev-parse HEAD
