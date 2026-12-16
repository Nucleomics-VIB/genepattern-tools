#!/usr/bin/env bash
#
# test_tabix_search.sh - check the tabix index test of scripts/tabix_search.sh
#
# Stephane Plaisance - VIB Nucleomics Core - 2026-12-16
# tests scripts/tabix_search.sh v1.0 (issue #2, shellcheck SC2157)
#
# Run from the repo root: bash tests/test_tabix_search.sh
# A stub replaces tabix, so no real tabix is necessary.

set -u

here=$(cd "$(dirname "$0")" && pwd)
script="${here}/../scripts/tabix_search.sh"
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

# stub tabix: write its arguments to a file
stub="${work}/tabix_stub"
cat > "${stub}" <<EOF
#!/usr/bin/env bash
echo "\$@" > "${work}/stub_called"
EOF
chmod 755 "${stub}"

fail=0
check() {
  if [ "$1" = "ok" ]; then
    echo "PASS: $2"
  else
    echo "FAIL: $2"
    fail=1
  fi
}

cd "${work}" || exit 1

# case 1: no .tbi file next to the input -> the script stops with exit 1
: > noindex.gz
out=$(bash "${script}" -P "${stub}" -i noindex.gz -q chr1:1-100 2>&1)
rc=$?
[ "${rc}" -eq 1 ] && check ok "no index: exit code 1" || check ko "no index: exit code 1 (got ${rc})"
case "${out}" in
  *"no tabix index found"*) check ok "no index: error message" ;;
  *) check ko "no index: error message" ;;
esac
[ ! -e stub_called ] && check ok "no index: tabix not called" || check ko "no index: tabix not called"

# case 2: a .tbi file next to the input -> the script calls tabix
: > withindex.gz
: > withindex.gz.tbi
bash "${script}" -P "${stub}" -i withindex.gz -q chr1:1-100 >/dev/null 2>&1
rc=$?
[ "${rc}" -eq 0 ] && check ok "with index: exit code 0" || check ko "with index: exit code 0 (got ${rc})"
if [ -e stub_called ] && [ "$(cat stub_called)" = "withindex.gz chr1:1-100" ]; then
  check ok "with index: tabix called with file and query"
else
  check ko "with index: tabix called with file and query"
fi

exit "${fail}"
