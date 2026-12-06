# syntax=docker/dockerfile:1

ARG PYTHON_VERSION=3.12
FROM python:${PYTHON_VERSION}-slim

# Python runtime
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_ROOT_USER_ACTION=ignore

# Build metadata
ARG VERSION=dev
ARG COMMIT=""
ARG PYPI_MIRROR=https://mirrors.cernet.edu.cn/pypi/web/simple

ENV APP_VERSION=${VERSION} \
    APP_COMMIT=${COMMIT}

WORKDIR /app

# Install Python dependencies first for better layer caching
COPY requirements.txt /tmp/requirements.txt

RUN python -m pip install -i "${PYPI_MIRROR}" --upgrade pip \
    && python -m pip install -i "${PYPI_MIRROR}" -r /tmp/requirements.txt \
    && rm -f /tmp/requirements.txt

# Copy application
COPY app/ /app/
COPY README.md /README.md

# Create non-root user
RUN groupadd --system app \
    && useradd --system \
       --gid app \
       --home-dir /nonexistent \
       --no-create-home \
       app \
    && mkdir -p /app/data \
    && chown -R app:app /app

USER app

EXPOSE 8000

HEALTHCHECK \
    --start-period=30s \
    --interval=30s \
    --timeout=5s \
    --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/-/health', timeout=3)" || exit 1

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000", "--app-dir", "/app", "--proxy-headers"]
