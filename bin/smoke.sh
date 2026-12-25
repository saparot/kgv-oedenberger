#!/usr/bin/env bash
# Compares status, redirect target and <title> of every public page with the live site.
# Usage: bin/smoke.sh <base-url>       Exit 0 only if every check passes.
set -uo pipefail

[ $# -eq 1 ] || { echo "Usage: bin/smoke.sh <base-url>" >&2; exit 2; }
base=${1%/}
live=https://www.oedenberger.de

# All GET routes without parameters outside /administration, see: bin/console debug:router
# (/logout is left out, it only ends a session)
paths='/
/news
/contact
/login
/register
/impressum
/datenschutz
/willkommen.htm
/verein/vorstand
/verein/satzung
/verein/gartenordnung
/verein/geschichte
/verein/kosten
/verein/downloads
/table/of/fees
/penalty/order
/mein-garten/10-gebote
/mein-garten/garten-gestaltung
/mein-garten/garten-gestaltung-was-nicht-geht
/mein-garten/aufloesung
/anlage/freie-gaerten
/anlage/uebersicht
/anlage/anfahrt
/anlage/schul-garten
/area/playground
/area/walk-through'

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# <url> <body file>: prints "status|redirect path|title"
summary() {
    local meta title
    : > "$2"
    meta=$(curl -s --max-time 20 -o "$2" -w '%{http_code}|%{redirect_url}' "$1" | sed -E 's#https?://[^/]+##')
    title=$(tr '\n' ' ' < "$2" | sed -E 's#https?://[^/<]+##g' | sed -nE 's#.*<title>[[:space:]]*([^<]*[^<[:space:]])[[:space:]]*</title>.*#\1#p')
    echo "$meta|$title"
}

check() {
    local path=$1 id=$2 expected actual errors status='200'
    case $path in /register|/willkommen.htm) status='30[12]' ;; esac
    expected=$(summary "$live$path" "$tmp/$id.live")
    actual=$(summary "$base$path" "$tmp/$id.body")
    # tags are removed, because PHP prints "<b>Warning</b>:"
    errors=$(sed 's/<[^>]*>//g' "$tmp/$id.body" | grep -oE '(Deprecated|Warning|Fatal error):' | sort -u | tr '\n' ' ')
    if [ "${expected%%|*}" = 000 ]; then
        echo "FAIL $path: live site not reachable"
    elif [[ ! ${actual%%|*} =~ ^$status$ ]]; then
        # checked on its own, because both sides can be broken in the same way
        echo "FAIL $path: status ${actual%%|*}, expected $status"
    elif [ "$actual" != "$expected" ]; then
        echo "FAIL $path: expected [$expected], got [$actual]"
    elif [ -n "$errors" ]; then
        echo "FAIL $path: PHP messages in the page: $errors"
    else
        echo "ok   $path [$actual]"
    fi > "$tmp/$id.result"
}

n=0
while read -r path; do
    n=$((n + 1))
    check "$path" "$(printf '%03d' $n)" &
    [ $((n % 6)) -eq 0 ] && wait
done <<< "$paths"
wait

cat "$tmp"/*.result
ok=$(cat "$tmp"/*.result | grep -c '^ok')
echo "$ok of $n checks passed"
[ "$ok" -eq "$n" ]
