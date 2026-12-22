# geek-base — shared Alpine runtime base for small Python media services.
#
# Contents: Python 3.13 (Alpine), ffmpeg/ffprobe, rclone, aria2, su-exec,
# postgresql-client, tzdata, ca-certificates.
#
# Rebuilt monthly by GitHub Actions to pick up Alpine package fixes. The Python
# image is pinned by digest; Dependabot opens a PR when 3.13-alpine3.24 moves.
# Tags: `3.13`, `latest` and the immutable `3.13-YYYYMMDD-<sha>`.
FROM python:3.13-alpine3.24@sha256:9ef1a599f863231c3d91e941389bfdc4a2d6070557243d54df1a4e57015b960e

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

# The upgrades patch what the pinned base image shipped with; without them the
# CVE gate in publish.yml fails as soon as Alpine or pip releases a fix.
RUN apk upgrade --no-cache \
    && apk add --no-cache ca-certificates tzdata ffmpeg rclone aria2 su-exec postgresql-client \
    && pip install --root-user-action=ignore --upgrade pip
