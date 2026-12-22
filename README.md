# geek-base

Shared Alpine runtime base image for small Python media services.

```
docker pull gokhanofficial/geek-base:3.13
```

| Included | Why |
|---|---|
| Python 3.13 (Alpine 3.24) | runtime |
| ffmpeg / ffprobe | thumbnails, metadata |
| rclone | serve cloud storage over loopback WebDAV/HTTP |
| aria2, su-exec | downloads, dropping root in entrypoints |
| postgresql-client | `pg_dump` / `pg_restore` backups |
| tzdata, ca-certificates | |

Also sets `PYTHONUNBUFFERED=1`, `PYTHONDONTWRITEBYTECODE=1`, `PIP_NO_CACHE_DIR=1`,
`PIP_DISABLE_PIP_VERSION_CHECK=1`.

Several services on one host built `FROM gokhanofficial/geek-base` store these
layers only once (~450 MB uncompressed instead of per image).

Multi-arch: `linux/amd64` and `linux/arm64`.

## Tags

- `3.13` — most recent build of the Python 3.13 series
- `3.13-YYYYMMDD-<sha>` — one build (UTC date and short commit), never overwritten; use it for pinning
- `latest` — same image as `3.13`

The old `YYYY.MM` tags are no longer updated.

Rebuilt automatically on the 1st of every month (`.github/workflows/publish.yml`)
to pick up Alpine package fixes. Downstream images get them with
`docker compose build --pull`.

## Updates

The Python image is pinned by digest and stays on the 3.13 series. When
`python:3.13-alpine3.24` is rebuilt, for example for a Python 3.13 patch release,
Dependabot opens a pull request with the new digest; it is merged and published
automatically once the checks pass. Updates to the GitHub Actions, which are pinned
by commit SHA, need a manual merge because `GITHUB_TOKEN` may not change workflow files.

To move to another Python series, change `Dockerfile`, `PYTHON_SERIES` in
`publish.yml`, the `ignore` rule in `dependabot.yml` and this README together.

## Checks before publishing

Every build, including pull requests, runs these on both architectures:

- `tests/smoke.sh`: `python3` (`ssl`, `sqlite3`), a short `ffmpeg` encode, `rclone`,
  `aria2c`, `pg_dump` and `su-exec`
- a Trivy scan that fails on HIGH and CRITICAL vulnerabilities with a fix available;
  accepted findings are listed with a reason in `.trivyignore.yaml`

The digest that passed is the one copied to Docker Hub. It carries an SPDX SBOM and
build provenance:

```
docker buildx imagetools inspect gokhanofficial/geek-base:3.13 --format '{{ json .SBOM }}'
```

If a scheduled build fails, the workflow opens an issue.

## Usage

```dockerfile
FROM gokhanofficial/geek-base:3.13
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt
```

## Publishing setup

The workflow pushes to Docker Hub when these repository secrets exist:
`DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN` (a Docker Hub access token with
Read & Write scope). Without them it only builds and tests.

## License

MIT
