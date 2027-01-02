#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Run the test suites and write machine-readable results.
#
#   scripts/test.sh                 all suites: unit property golden action concurrent
#   scripts/test.sh unit golden     just those
#   PROP_CASES=50000 scripts/test.sh property
#
# Results: build/test-results/<suite>.json (and unit.xml, JUnit), plus
# build/test-results/summary.json. tools/agent_report.py reads them.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2

COBC=${COBC:-cobc}
COBFLAGS=${COBFLAGS:--Wall -Werror}
# Tests build with runtime checks: an out-of-range subscript or reference
# modification stops the program instead of reading a neighbour's bytes.
TEST_COBFLAGS=${TEST_COBFLAGS:--debug}
export COB_CFLAGS=${COB_CFLAGS:--pipe}
OUT=build/test-results
mkdir -p "$OUT" build/bin
suites=("$@")
[ ${#suites[@]} -eq 0 ] && suites=(unit property golden action concurrent)

failed_suites=0

record() { # suite passed failed seconds
  printf '{"suite": "%s", "passed": %d, "failed": %d, "seconds": %s}\n' \
    "$1" "$2" "$3" "$4" > "$OUT/$1.json"
  if [ "$3" -ne 0 ]; then failed_suites=$((failed_suites + 1)); fi
}

# MUTANT=src/lib/NAME.cbl (tools/mutate.py sets it): only NAME's suite,
# built once and stopped at the first crash. cutlass would rebuild it to
# resume after each one; a mutant is dead by then.
run_mutant() {
  local suite prog=build/bin/mutant
  suite=tests/unit/$(basename "${MUTANT%.cbl}").cut
  python3 third_party/cutlass/cutlass.py "$suite" -I src/copy --emit \
    > "$prog.cbl" || exit 1
  # shellcheck disable=SC2086 # a list of flags
  $COBC -x $TEST_COBFLAGS -I src/copy -o "$prog" "$prog.cbl" || exit 1
  # The tests take a fraction of a second: one that loops is stopped.
  (ulimit -t 2 && exec "./$prog") > "$prog.txt" 2>&1 || exit 1
  grep -q '^##CUT:DONE' "$prog.txt" && ! grep -q '^##CUT:FAIL' "$prog.txt"
  exit
}

run_unit() {
  local start=$SECONDS log=$OUT/unit.log
  [ -n "${MUTANT:-}" ] && run_mutant
  python3 third_party/cutlass/cutlass.py tests/unit -I src/copy \
    --cobc-flags="$TEST_COBFLAGS" --junit "$OUT/unit.xml" 2>&1 \
    | grep -v -e _FORTIFY_SOURCE -e 'previous definition' | tee "$log"
  local summary passed failed errors
  summary=$(grep -E '^[0-9]+ tests: ' "$log" | tail -1)
  if [ -z "$summary" ]; then
    echo "unit: cutlass did not finish"
    record unit 0 1 $((SECONDS - start))
    return
  fi
  passed=$(sed -E 's/.* ([0-9]+) passed.*/\1/' <<<"$summary")
  failed=$(sed -E 's/.* ([0-9]+) failed.*/\1/' <<<"$summary")
  errors=$(sed -E 's/.* ([0-9]+) errors.*/\1/' <<<"$summary")
  record unit "$passed" $((failed + errors)) $((SECONDS - start))
}

# Each tests/property/NAME.cbl is a main program linked with the library;
# it exits non-zero when a property fails.
run_property() {
  local start=$SECONDS passed=0 failed=0 prog name
  for prog in tests/property/*.cbl; do
    name=$(basename "${prog%.cbl}" | tr '[:upper:]' '[:lower:]')
    # shellcheck disable=SC2086 # COBFLAGS is a list of flags
    if ! $COBC -x $COBFLAGS $TEST_COBFLAGS -I src/copy -o "build/bin/$name" \
         "$prog" src/lib/*.cbl; then
      echo "property: $prog does not compile"
      failed=$((failed + 1))
    elif "./build/bin/$name"; then
      passed=$((passed + 1))
    else
      failed=$((failed + 1))
    fi
  done
  record property "$passed" "$failed" $((SECONDS - start))
}

# tests/golden/NAME.in is a job, run in an empty directory with a copy of
# examples/ in root/ and the clock stopped, so nothing is left over from
# another run. Next to it:
#   NAME.out    the exact listing
#   NAME.rc     the exit status, if it isn't 0
#   NAME.args   the arguments, split on blanks (default: --root root -)
#   NAME.env    environment variables, NAME=value lines
#   NAME.files/ files put in the directory before the run
#   NAME.want/  files that must be there after it, with this content
run_golden() {
  local start=$SECONDS passed=0 failed=0 root=$PWD
  if ! make --no-print-directory -s build; then
    record golden 0 1 0
    return
  fi
  for input in tests/golden/*.in; do
    local name want_rc=0 got_rc dir args=(--root root -) env=() wanted ok=1
    name=$(basename "${input%.in}")
    local base=$root/tests/golden/$name
    [ -f "$base.rc" ] && want_rc=$(cat "$base.rc")
    [ -f "$base.args" ] && read -r -a args < "$base.args"
    [ -f "$base.env" ] && mapfile -t env < "$base.env"
    dir=$root/build/golden/$name
    rm -rf "$dir"
    mkdir -p "$dir"
    cp -r examples "$dir/root"
    [ -d "$base.files" ] && cp -r "$base.files/." "$dir/"
    (cd "$dir" && env COBJCL_CLOCK=202612220900 "${env[@]}" \
      "$root/build/cobjcl" "${args[@]}" < "$root/$input" > out.txt 2> err.txt)
    got_rc=$?
    diff -u "$base.out" "$dir/out.txt" > "$dir/diff.txt" || ok=0
    [ "$got_rc" = "$want_rc" ] || ok=0
    if [ -d "$base.want" ]; then
      while IFS= read -r wanted; do
        diff -u "$base.want/$wanted" "$dir/$wanted" >> "$dir/diff.txt" 2>&1 \
          || ok=0
      done < <(cd "$base.want" && find . -type f | sort)
    fi
    if [ "$ok" = 1 ]; then
      passed=$((passed + 1))
      echo "  PASS  golden $name"
    else
      failed=$((failed + 1))
      echo "  FAIL  golden $name (exit $got_rc, want $want_rc)"
      sed 's/^/        /' "$dir/diff.txt"
    fi
  done
  record golden "$passed" "$failed" $((SECONDS - start))
}

# The GitHub Action's script, run as a runner runs it.
run_action() {
  local start=$SECONDS log=$OUT/action.log passed failed
  python3 -m unittest -v tests/action/test_action.py > "$log" 2>&1
  passed=$(grep -c '\.\.\. ok$' "$log")
  failed=$(grep -cE '\.\.\. (FAIL|ERROR)$' "$log")
  if ! grep -qE '^(OK|FAILED)' "$log"; then failed=$((failed + 1)); fi
  if [ "$failed" -ne 0 ]; then cat "$log"; fi
  echo "  $passed of $((passed + failed)) action tests passed"
  record action "$passed" "$failed" $((SECONDS - start))
}

# Jobs in one root at the same time, in separate cobjcl processes.
run_concurrent() {
  local start=$SECONDS log=$OUT/concurrent.log passed failed
  if ! make --no-print-directory -s build; then
    record concurrent 0 1 0
    return
  fi
  python3 -m unittest -v tests/concurrent/test_concurrent.py > "$log" 2>&1
  passed=$(grep -c '\.\.\. ok$' "$log")
  failed=$(grep -cE '\.\.\. (FAIL|ERROR)$' "$log")
  if ! grep -qE '^(OK|FAILED)' "$log"; then failed=$((failed + 1)); fi
  if [ "$failed" -ne 0 ]; then cat "$log"; fi
  echo "  $passed of $((passed + failed)) concurrent tests passed"
  record concurrent "$passed" "$failed" $((SECONDS - start))
}

for s in "${suites[@]}"; do
  case $s in
    unit) run_unit ;;
    property) run_property ;;
    golden) run_golden ;;
    action) run_action ;;
    concurrent) run_concurrent ;;
    *) echo "scripts/test.sh: no suite '$s' (unit, property, golden, action, concurrent)"; exit 2 ;;
  esac
done

python3 - "$OUT" "${suites[@]}" <<'PY'
import json, pathlib, sys
out = pathlib.Path(sys.argv[1])
suites = [json.loads((out / f"{name}.json").read_text()) for name in sys.argv[2:]]
(out / "summary.json").write_text(json.dumps({"suites": suites}, indent=2) + "\n")
for s in suites:
    print(f"{s['suite']:>9}: {s['passed']} passed, {s['failed']} failed")
PY

if [ "$failed_suites" -ne 0 ]; then
  echo "test: FAILED ($failed_suites suite(s)). Fix the code or the test;"
  echo "never skip, weaken or delete a test to get past this."
  exit 1
fi
echo "test: ok"
