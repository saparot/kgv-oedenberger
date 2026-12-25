#!/usr/bin/env bash
# Replaces the content of the local database `kgvdb` with an SQL dump.
# Usage: bin/import-dump.sh <dump.sql>
set -euo pipefail

fail() { echo "Error: $*" >&2; exit 1; }

[ $# -eq 1 ] || fail "usage: bin/import-dump.sh <dump.sql>"
[ -f "$1" ] || fail "file not found: $1"

repo=$(cd "$(dirname "$0")/.." && pwd -P)
dump=$(realpath "$1")

# The repo is public, so a dump must never lie inside it.
dir=$(dirname "$dump")
while :; do
    [ "$dir" -ef "$repo" ] && fail "the dump lies inside the repo, move it elsewhere: $dump"
    [ "$dir" = / ] && break
    dir=$(dirname "$dir")
done

cd "$repo"
# Runs inside the local container only, as a user without rights on other databases.
db() { docker compose exec -T kgvdb mariadb -udeveloper -pinsecure-dev-pw --default-character-set=utf8mb4 "$@"; }

db -e 'SELECT 1' >/dev/null || fail "database not reachable, start it with: docker compose up -d"

db -e 'DROP DATABASE IF EXISTS `kgvdb`; CREATE DATABASE `kgvdb` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci'
db kgvdb < "$dump" || fail "import stopped, the local database is incomplete"
db --table kgvdb < bin/db-counts.sql
