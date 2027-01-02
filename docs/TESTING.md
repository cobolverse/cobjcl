# Testing

Six kinds of tests, plus a check that the tests are any good.

| Kind | Where | Runs with | Proves |
|---|---|---|---|
| Unit | `tests/unit/*.cut` | `make unit` (cutlass) | each paragraph does what its spec case says |
| Property | `tests/property/` | `make property` | invariants hold over thousands of random inputs |
| Golden | `tests/golden/` | `make golden` | the program's exact output and exit status |
| Action | `tests/action/` | `make action` | the action's script: outputs, annotations, summary |
| Concurrent | `tests/concurrent/` | `make concurrent` | cobjcl processes running jobs in one root at once keep apart |
| Mutation | `src/lib/` | `make mutation` | the tests above fail when the code is wrong |

`make test` runs the first five; CI also runs mutation and coverage.

## Unit tests (cutlass)

[cutlass](https://github.com/cobolverse/cutlass) merges a `.cut` suite into
the program under test, so a test can `MOVE` into its data and `PERFORM` its
paragraphs directly:

```cobol
       TESTCASE "TC-EXPR-007 division by zero"
           MOVE "1/0" TO CEXP-TEXT
           PERFORM EVALUATE-TEXT
           EXPECT CEXP-STATUS TO BE "13"
           EXPECT CEXP-COLUMN TO BE 2
```

Test titles start with the spec case ID. Tests build with `cobc -debug`, so an
out-of-range reference modification stops the test instead of reading a
neighbour's bytes. Results: `build/test-results/unit.xml` (JUnit).

## Property tests

`tests/property/JCLPROP.cbl` makes random expressions, commands and file names
with a seeded LCG and checks six properties (`TC-EXPR-P1` to `TC-NAME-P1`).
Every `tests/property/*.cbl` is a main program linked with `src/lib/`. 5,000 cases by
default; a failure prints `PROP_SEED`, and
`PROP_SEED=1234 PROP_CASES=1 make property` replays it.

## Golden tests

`NAME.in` is a job stream. It runs in an empty directory with a copy of
`examples/` as the root and the clock stopped at 2026-12-22 09:00. The listing
must equal `NAME.out` byte for byte, and the exit status `NAME.rc`.

| File | |
|---|---|
| `NAME.args` | the command line, instead of `--root root -` |
| `NAME.env` | environment variables |
| `NAME.files/` | copied into the directory first |
| `NAME.want/` | files that must be there afterwards, with this content |

`tests/golden/cases.txt` lists which spec cases each proves.

## The page

`node site/test/golden.mjs build/site` runs the examples and nine of the
golden jobs in WebAssembly and compares the listings. `site/test/page.mjs`
uses the page in Chrome at desktop and phone size. `pages.yml` runs both.

## Mutation testing

`tools/mutate.py` makes one small change at a time to `src/lib/` (swap `<`
for `<=`, `ADD` for `SUBTRACT`, `AND` for `OR`, a literal off by one, delete
a statement), runs that program's unit tests on a scratch copy, and counts which
mutants the tests kill. The score must stay at or above
`quality.mutation.min_score` in `project.yaml`.

A survivor is a behaviour no test checks. Kill it with a test, or, if no
input could tell the mutant from the original, list it in
`tests/mutation/equivalent.txt` with the reason.

## Spec traceability

`make check-specs` fails if a case in an implemented spec has no test that
names it, or a test names a case no spec defines.

## Coverage

`make coverage` (cobcov) reports line, branch and paragraph coverage and fails
under `quality.coverage.min_lines`. Coverage is a floor, not the goal:
mutation testing is the stronger check.

## Rules

- Every bug fix comes with a test that failed before the fix.
- Never delete, skip or weaken a test to get green.
- Assert exact values.
