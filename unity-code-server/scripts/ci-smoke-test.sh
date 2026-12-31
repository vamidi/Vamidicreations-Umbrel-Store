#!/usr/bin/env bash
# Smoke test for the unity-code-server image.
# Used by .github/workflows/release.yml (test job) and runnable locally:
#
#   bash scripts/ci-smoke-test.sh unity-code-server:ci
#
# It checks:
#   1. the tools baked into the image (dotnet SDK, Unity CLI, DotRush VSIX,
#      MSBuild bridge targets, first-run init script)
#   2. that a container starts, the init script installs DotRush and seeds
#      settings.json, and code-server answers on port 8443 with a login redirect.
set -euo pipefail

IMAGE="${1:-unity-code-server:ci}"
PORT="${CI_SMOKE_PORT:-18443}"
CONTAINER="unity-code-server-ci-smoke"

cleanup() {
    docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "== 1. image contents =="
docker run --rm --entrypoint /bin/sh "$IMAGE" -c '
    set -eu
    dotnet --version
    test -x /usr/local/bin/unity
    unity --version 2>&1 | tail -n 1
    test -f /opt/unity-linux/UnityLinuxFix.targets
    test -f /opt/code-server/defaults/settings.json
    test -f /opt/code-server/defaults/settings.generic.json
    test -x /custom-cont-init.d/50-unity-code-server
    bash -n /custom-cont-init.d/50-unity-code-server
    ls /opt/code-server/extensions/nromanov.dotrush-*.vsix >/dev/null
    echo "image checks OK"
'

echo "== 2. container start, init script and web UI =="
cleanup
docker run -d --name "$CONTAINER" \
    -p "127.0.0.1:${PORT}:8443" \
    -e PASSWORD=ci-smoke-test \
    "$IMAGE" >/dev/null

code="000"
for _ in $(seq 1 90); do
    code="$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT}/" || true)"
    if [ "$code" = "302" ]; then
        break
    fi
    sleep 2
done

if [ "$code" != "302" ]; then
    echo "code-server did not answer with HTTP 302 on port ${PORT} (last: ${code})" >&2
    docker logs "$CONTAINER" >&2 || true
    exit 1
fi
echo "code-server login redirect OK (HTTP ${code})"

docker exec "$CONTAINER" sh -c '
    set -eu
    test -f /config/data/User/settings.json
    grep -q "dotrush.roslyn.restoreProjectsBeforeLoading" /config/data/User/settings.json
    ls /config/extensions | grep -q "nromanov.dotrush"
'
echo "bundled DotRush extension and settings seeded OK"
echo "smoke test passed"
