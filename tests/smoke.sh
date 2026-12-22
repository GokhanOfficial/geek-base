#!/bin/sh
# shellcheck shell=busybox
# Runs inside the built image: every tool the README promises must actually work.
# Usage: docker run --rm --network none -e PYTHON_SERIES=3.13 \
#          -v "$PWD/tests/smoke.sh:/smoke.sh:ro" IMAGE sh /smoke.sh
set -euo pipefail   # busybox ash supports pipefail

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
echo "== $(uname -m)"

echo "== python3"
python3 - <<'PY'
import os, sqlite3, ssl, sys, zoneinfo

series = "%d.%d" % sys.version_info[:2]
expected = os.environ["PYTHON_SERIES"]
assert series == expected, f"Python {series}, expected {expected}"
assert ssl.create_default_context().get_ca_certs(), "no CA certificates loaded"
db = sqlite3.connect("smoke.db")
db.execute("create table t (v text)")
db.execute("insert into t values ('ok')")
db.commit()
assert db.execute("select v from t").fetchone() == ("ok",)
zoneinfo.ZoneInfo("Europe/Istanbul")
print(sys.version, ssl.OPENSSL_VERSION, "sqlite", sqlite3.sqlite_version, sep=" | ")
PY
pip --version

echo "== ffmpeg"
ffmpeg -nostdin -hide_banner -loglevel error \
    -f lavfi -i testsrc=duration=1:size=320x240:rate=10 \
    -f lavfi -i sine=duration=1 \
    -c:v libx264 -preset ultrafast -pix_fmt yuv420p -c:a aac video.mp4
codecs=$(ffprobe -v error -show_entries stream=codec_name -of csv=p=0 video.mp4 | sort | xargs)
[ "$codecs" = "aac h264" ] || { echo "unexpected codecs: $codecs" >&2; exit 1; }
ffmpeg -nostdin -hide_banner -loglevel error -i video.mp4 -frames:v 1 thumb.jpg
[ -s thumb.jpg ]
ffmpeg -version | sed -n 1p

echo "== rclone"
rclone --config /dev/null copyto video.mp4 copied.mp4
cmp video.mp4 copied.mp4
rclone version | sed -n 1p

echo "== aria2c"
aria2c --version | sed -n 1p

echo "== postgresql-client"
pg_dump --version
pg_restore --version

echo "== su-exec"
uid=$(su-exec nobody id -u)
[ "$uid" = "$(id -u nobody)" ] && [ "$uid" != 0 ] || { echo "su-exec kept uid $uid" >&2; exit 1; }

echo "== all good"
