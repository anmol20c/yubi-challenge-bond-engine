# Production container: pinned interpreter, pinned (test-only) dependencies, no network at run time.
FROM python:3.13.1-slim-bookworm

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PYTHONHASHSEED=0 \
    PYTHONPATH=/app/src

WORKDIR /app
COPY requirements-lock.txt .
RUN pip install --no-cache-dir -r requirements-lock.txt

COPY . .

# Default: the end-to-end evaluation run (about 10 s). Override with `pytest` to run the suite.
CMD ["python", "-m", "yubi_bonds", "demo"]
