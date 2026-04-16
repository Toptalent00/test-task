# Compatibility-first image: the upstream repository documents Python 3.5.2.
# For a real production rollout, upgrading the application/runtime would be a
# higher priority than preserving this base image.
ARG PYTHON_IMAGE=python:3.5-slim
FROM ${PYTHON_IMAGE}

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080 \
    DJANGO_SETTINGS_MODULE=conduit.settings_gcp

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Newer pip/setuptools releases dropped Python 3.5 support.
RUN pip install --no-cache-dir "pip<21" "setuptools<50" wheel

COPY requirements.txt requirements-prod.txt ./
RUN pip install --no-cache-dir -r requirements.txt -r requirements-prod.txt

COPY . .
RUN chmod +x /app/entrypoint.sh

EXPOSE 8080
CMD ["/app/entrypoint.sh"]
