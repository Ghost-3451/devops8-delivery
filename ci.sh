#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
: "${BUILD_NUMBER:?Run this script from Jenkins}"
sha=$(git rev-parse HEAD)
version="b${BUILD_NUMBER}-${sha:0:12}"
tools="delivery8-tools:$version"
candidate="delivery8-candidate:$version"
release="delivery8:$version"
mkdir -p reports

case "${1:-}" in
  info)
    printf 'BUILD_NUMBER=%s\nCOMMIT=%s\nTARGET=%s\n' \
        "$BUILD_NUMBER" "$sha" "$release" | tee reports/build.txt
    git log -1 --oneline
    docker version --format 'Docker Engine {{.Server.Version}}'
    ;;
  tools)
    docker build --target tools -t "$tools" .
    ;;
  lint)
    docker run --rm --network none "$tools" \
        ruff check --no-cache --select E,F,S --line-length 100 delivery.py tests \
        2>&1 | tee reports/ruff.log
    ;;
  audit)
    cat requirements.txt | tee reports/requirements.txt
    if ! awk 'NR != 1 || !/^PyYAML==[0-9]+([.][0-9]+)+$/ {bad=1}
              END {exit (bad || NR != 1)}' requirements.txt; then
        echo 'Expected exactly one pinned PyYAML version.' | tee reports/audit.log
        exit 1
    fi
    docker run --rm "$tools" python -m pip_audit -r requirements.txt \
        --strict --no-deps --disable-pip --progress-spinner off \
        2>&1 | tee reports/audit.log
    ;;
  build)
    docker build --target runtime \
        --label "org.opencontainers.image.revision=$sha" \
        --label "org.opencontainers.image.version=$version" \
        -t "$candidate" .
    ;;
  test)
    docker run --rm --network none -i --entrypoint python "$candidate" - -v \
        < tests/test_delivery.py 2>&1 | tee reports/tests.log
    grep -Eq '^Ran ([89]|[1-9][0-9]+) tests? in ' reports/tests.log
    grep -qx 'OK' reports/tests.log
    ;;
  smoke)
    docker run --rm --network none "$candidate" city 3 | tee reports/smoke.log
    test "$(cat reports/smoke.log)" = '270 RUB'
    ;;
  package)
    mkdir -p dist
    git archive --format=tar.gz --prefix=delivery8/ -o "dist/delivery8-$version.tar.gz" "$sha"
    image_id=$(docker image inspect --format '{{.Id}}' "$candidate")
    printf 'IMAGE=%s\nID=%s\nCOMMIT=%s\nBUILD=%s\n' \
        "$release" "$image_id" "$sha" "$BUILD_NUMBER" | tee dist/release.txt
    (cd dist && sha256sum "delivery8-$version.tar.gz" release.txt > SHA256SUMS)
    ;;
  publish)
    docker tag "$candidate" "$release"
    docker tag "$release" delivery8:stable
    echo "Published $release and delivery8:stable"
    ;;
  cleanup)
    for image in "$candidate" "$tools"; do
        if docker image inspect "$image" >/dev/null 2>&1; then
            docker image rm "$image"
        fi
    done
    ;;
  *)
    echo 'Unknown CI step' >&2
    exit 2
    ;;
esac
