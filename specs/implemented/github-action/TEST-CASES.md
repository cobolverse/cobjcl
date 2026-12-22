# Test cases: github-action

| ID | Case | Expected | Test |
|---|---|---|---|
| TC-ACT-001 | A job that ends well | outputs, variables, summary, spool file | tests/action/test_action.py |
| TC-ACT-002 | A job with an error | exit 1, `flushed`, annotation on the line | tests/action/test_action.py |
| TC-ACT-003 | `vars` with empty lines, blanks, `=`, CRLF | each set as written | tests/action/test_action.py |
| TC-ACT-004 | Markup in the listing; `summary: false` | escaped; no summary | tests/action/test_action.py |
| TC-ACT-005 | No job file; no root | exit 2 with an error | tests/action/test_action.py |
| TC-ACT-006 | `char` and `cobc-flags` | reach the runner | tests/action/test_action.py |
