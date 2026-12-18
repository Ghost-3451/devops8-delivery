#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
export DOCKER_HOST=unix:///var/run/docker.sock
sha=$(git rev-parse HEAD)
file=$(git rev-parse --git-path delivery8-last-ok)
id=$(docker image inspect --format '{{.Id}}' delivery8:stable)
rev=$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.revision"}}' delivery8:stable)
version=$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.version"}}' delivery8:stable)
printf 'Git HEAD     %s\nStable SHA   %s\nStable ID    %s\nRelease      delivery8:%s\n' \
    "$sha" "$rev" "$id" "$version"
docker image ls delivery8 --format 'table {{.Repository}}\t{{.Tag}}\t{{.ID}}'
test "$(docker image inspect --format '{{.Id}}' "delivery8:$version")" = "$id"
price=$(docker run --rm --network none delivery8:stable city 3)
echo "city, 3 kg -> $price"
test "$price" = '270 RUB'

case "${1:-}" in
  ok|repeat)
    test "$rev" = "$sha"
    if [[ $1 == repeat ]]; then
        read -r previous_id previous_sha previous_version < "$file"
        test "$rev" = "$previous_sha"
        test "$version" != "$previous_version"
        echo "Same commit, new build: $previous_version -> $version"
    fi
    printf '%s %s %s\n' "$id" "$rev" "$version" > "$file"
    echo 'PASS: stable matches HEAD'
    ;;
  blocked)
    read -r previous_id previous_sha previous_version < "$file"
    test "$sha" != "$rev"
    test "$id $rev $version" = "$previous_id $previous_sha $previous_version"
    tags=$(docker image ls delivery8 --format '{{.Tag}}')
    if grep -Fq -- "-${sha:0:12}" <<< "$tags"; then
        echo 'FAIL: a release tag exists for this commit' >&2
        exit 1
    fi
    echo 'PASS: no release for HEAD, previous stable unchanged'
    ;;
  *)
    echo 'Usage: bash check-release.sh ok|blocked|repeat' >&2
    exit 2
    ;;
esac
