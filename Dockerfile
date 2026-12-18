FROM python:3.12-slim AS tools
WORKDIR /work
ENV HOME=/tmp PYTHONDONTWRITEBYTECODE=1
RUN python -m pip install --no-cache-dir --disable-pip-version-check \
    "ruff==0.17.8" "pip-audit==2.10.1"
COPY --chown=10001:10001 delivery.py requirements.txt ./
COPY --chown=10001:10001 tests/test_delivery.py tests/
USER 10001:10001

FROM python:3.12-slim AS runtime
WORKDIR /app
ENV PYTHONDONTWRITEBYTECODE=1
COPY --chown=10001:10001 requirements.txt .
RUN python -m pip install --no-cache-dir --disable-pip-version-check \
    --only-binary=:all: --no-deps -r requirements.txt && python -m pip check
COPY --chown=10001:10001 delivery.py rates.yml ./
USER 10001:10001
ENTRYPOINT ["python", "delivery.py"]
CMD ["city", "3"]
