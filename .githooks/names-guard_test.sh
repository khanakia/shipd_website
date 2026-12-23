#!/usr/bin/env bash
# Tests names-guard.sh and the hooks with a made-up word list and a throwaway
# repository. Run: npm run test:hooks
set -euo pipefail
dir=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/names-guard-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
export NAMES_GUARD_TERMS=$tmp/terms.txt NAMES_GUARD_ALLOW=$tmp/allow.txt
printf '# test list\nwidgetcorp\nbig acme\n' > "$NAMES_GUARD_TERMS"
printf 'widgetcorp-is-fine\n' > "$NAMES_GUARD_ALLOW"
# Built from parts, so this file passes the guard itself.
ip="198.18.$((3 * 7)).9" path="/Vol""umes/disk/x"
fail=0
check() { # check <pass|refuse> <what> <text>
	local got=pass
	printf '%s\n' "$3" | "$dir/names-guard.sh" 2>"$tmp/err" || got=refuse
	[ "$got" = "$1" ] || { echo "FAIL: $2: $got, want $1"; fail=1; }
	! grep -qi -e widgetcorp -e "$ip" "$tmp/err" || { echo "FAIL: $2: the hit was printed"; fail=1; }
}
check pass   "plain text" "hello, version 1.2.3"
check refuse "a name" "made for WidgetCorp."
check refuse "a name of two words" "the Big Acme deal"
check pass   "part of a word" "widgetcorporation"
check pass   "an allowed line" "widgetcorp-is-fine"
check refuse "an address" "host $ip"
check refuse "an address ending a sentence" "The host is $ip."
check refuse "an address beside an allowed one" "127.0.0.1 $ip"
check pass   "public addresses" "185.199.108.153 185.199.109.153 203.0.113.7 127.0.0.1:1313"
check refuse "a local path" "see $path"

git init -q "$tmp/repo"
cd "$tmp/repo"
git config user.name test; git config user.email test@example.com; git config commit.gpgsign false
git config core.hooksPath "$dir"
git init -q --bare "$tmp/remote"; git remote add origin "$tmp/remote"
hook() { # hook <pass|refuse> <what> <command...>
	local want=$1 what=$2 got=pass; shift 2
	"$@" >/dev/null 2>&1 || got=refuse
	[ "$got" = "$want" ] || { echo "FAIL: $what: $got, want $want"; fail=1; }
}
echo fine > a; git add a
hook pass   "clean commit" git commit -m "first"
hook pass   "clean push" git push origin HEAD:main
echo widgetcorp > b; git add b
hook refuse "name in a staged file" git commit -m "second"
hook refuse "name in the message" git commit --allow-empty -m "for widgetcorp"
git commit -q --no-verify -m "second"
hook refuse "push of a commit made without hooks" git push origin HEAD:main
[ "$fail" = 0 ] && echo "names-guard: all tests pass"
exit "$fail"
