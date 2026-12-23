#!/usr/bin/env bash
# names-guard: refuse text that must not reach this public repository.
#
#   names-guard.sh < text      exit 1 and report the line numbers on a hit
#
# Two checks:
#   1. Private names. The word list lives outside the repository, one term per
#      line, in ${NAMES_GUARD_TERMS:-~/.config/names-guard/terms.txt}; nothing
#      derived from it is stored here. Terms match as whole words, in any case.
#      Lines matching a pattern of ${NAMES_GUARD_ALLOW:-allow.txt beside it}
#      are let through. Without a list this check says so and is skipped.
#   2. Infrastructure: IPv4 addresses, home, volume and server paths. Allowed:
#      loopback, the documentation ranges and GitHub Pages' public addresses.
#
# Only line numbers are printed, never the text, so a log cannot leak a hit.
set -euo pipefail
export LC_ALL=C
config=$HOME/.config/names-guard
terms=${NAMES_GUARD_TERMS:-$config/terms.txt}
allow=${NAMES_GUARD_ALLOW:-$config/allow.txt}
work=$(mktemp -d "${TMPDIR:-/tmp}/names-guard.XXXXXX")
trap 'rm -rf "$work"' EXIT
cat > "$work/text"

lines() { grep -v -E '^[[:space:]]*(#|$)' "$1" || true; }

if [ -r "$terms" ]; then
	lines "$terms" > "$work/terms"
	if [ -s "$work/terms" ]; then
		grep -a -n -i -w -F -f "$work/terms" "$work/text" > "$work/names" || true
	fi
	if [ -s "${work}/names" ] && [ -r "$allow" ]; then
		lines "$allow" > "$work/allow"
		if [ -s "$work/allow" ]; then
			while IFS= read -r hit; do
				printf '%s\n' "${hit#*:}" | grep -a -q -i -E -f "$work/allow" || printf '%s\n' "$hit"
			done < "$work/names" > "$work/kept"
			mv "$work/kept" "$work/names"
		fi
	fi
else
	echo "names-guard: no word list at $terms; names not checked" >&2
fi

public='127\.0\.0\.1|0\.0\.0\.0|192\.0\.2\.[0-9]+|198\.51\.100\.[0-9]+|203\.0\.113\.[0-9]+|185\.199\.(108|109|110|111)\.153'
sed -E "s/(^|[^0-9.])($public)([^0-9.]|\$)/\1ok\3/g; s/(^|[^0-9.])($public)([^0-9.]|\$)/\1ok\3/g" "$work/text" |
	grep -a -n -E '(^|[^0-9.])([0-9]{1,3}\.){3}[0-9]{1,3}([^0-9.]|\.?$|\.[^0-9])|/(Volumes|Users|home|space|srv)/[A-Za-z0-9_.-]' > "$work/infra" || true

status=0
report() {
	[ -s "$work/$1" ] || return 0
	echo "names-guard: $2, line(s) of the checked text: $(cut -d: -f1 "$work/$1" | tr '\n' ' ')" >&2
	status=1
}
report names "a private name"
report infra "an IP address or a local or server path"
exit $status
