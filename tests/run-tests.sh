#!/bin/sh
# Regression tests for TATP.
#
# Usage: tests/run-tests.sh [--update] [TEST...]
#
# Runs every tests/*.ta file and every example listed in tests/examples.list
# (or only the TESTs given, as paths relative to the repository root), and
# compares the results of their commands (the "Reducing ...", "Checking ..."
# blocks of the output) with tests/expected/NAME.out. With --update, the
# expected files are (re)generated instead.
#
# Maude 3.2 or newer must be in the PATH, or given in the MAUDE variable.
# Each test is stopped and counted as failed after TIMEOUT seconds (default
# 300), when the timeout command is available.

MAUDE=${MAUDE:-maude}
TIMEOUT=${TIMEOUT:-300}
if command -v timeout > /dev/null 2>&1; then
  limit="timeout $TIMEOUT"
else
  limit=""
fi
root=$(cd "$(dirname "$0")/.." && pwd)
update=no
if [ "$1" = "--update" ]; then update=yes; shift; fi

if [ $# -eq 0 ]; then
  set -- $(cd "$root" && ls tests/*.ta) $(grep -v '^#' "$root/tests/examples.list")
fi

# Maude must be an executable file or a command in the PATH (shell aliases are
# not visible to this script)
if ! command -v "$MAUDE" > /dev/null 2>&1; then
  echo "ERROR: Maude not found: '$MAUDE'. Put it in the PATH or set MAUDE, e.g." >&2
  echo "       MAUDE=/path/to/maude tests/run-tests.sh" >&2
  exit 2
fi

mkdir -p "$root/tests/expected"
failed=0
for t in "$@"; do
  name=$(basename "$t" .ta)
  case "$t" in examples/*) name="example-$name" ;; esac
  expected="$root/tests/expected/$name.out"
  actual=$(mktemp)
  raw=$(mktemp)
  start=$(date +%s)
  (cd "$root/src" && printf 'load %s\nquit\n' "$root/$t" |
     PWD="$root/src" $limit "$MAUDE" -no-banner -no-advise -allow-files run-tatp-no-prompt.maude \
       > "$raw" 2>&1)
  status=$?
  secs=$(( $(date +%s) - start ))
  # Keep only the result blocks: from "Reducing"/"Checking" up to the closing
  # "|___" line, with escape sequences removed and wrapped lines joined.
  sed 's/\x1b\[[0-9;]*m//g' "$raw" |
    awk '/^(Reducing|Checking) /{inb=1; line=$0; next}
         inb && /^\|_/ {print line; inb=0; next}
         inb {sub(/^ +/, " "); line=line $0}
         /^Warning/ {print}' > "$actual"
  if [ -n "$limit" ] && [ $status -eq 124 ]; then
    echo "TIMEOUT  $name (more than ${TIMEOUT}s)"; failed=1
    rm -f "$actual" "$raw"
    continue
  fi
  if ! grep -q 'Welcome to TATP' "$raw"; then
    echo "ERROR    $name: TATP did not start; first lines of the output:"
    head -5 "$raw" | sed 's/^/         /'
    failed=1
    rm -f "$actual" "$raw"
    continue
  fi
  rm -f "$raw"
  if [ "$update" = yes ]; then
    cp "$actual" "$expected"
    echo "updated  $name (${secs}s)"
  elif [ ! -f "$expected" ]; then
    echo "MISSING  $name: no expected output (run with --update)"; failed=1
  elif diff -u "$expected" "$actual" > "$actual.diff"; then
    echo "ok       $name (${secs}s)"
  else
    echo "FAILED   $name (${secs}s)"; cat "$actual.diff"; failed=1
  fi
  rm -f "$actual" "$actual.diff"
done
exit $failed
