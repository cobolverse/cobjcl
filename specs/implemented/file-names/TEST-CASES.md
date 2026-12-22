# Test cases: file-names

| ID | Case | Expected | Test |
|---|---|---|---|
| TC-NAME-001 | A file in the logon group | the values in the test | tests/unit/MPENAME.cut |
| TC-NAME-002 | Another group, another account | the values in the test | tests/unit/MPENAME.cut |
| TC-NAME-003 | A lockword is read and left out | the values in the test | tests/unit/MPENAME.cut |
| TC-NAME-004 | Names MPE/iX can't have | the values in the test | tests/unit/MPENAME.cut |
| TC-NAME-005 | The six system files | the values in the test | tests/unit/MPENAME.cut |
| TC-NAME-006 | A back reference | the values in the test | tests/unit/MPENAME.cut |
| TC-NAME-007 | Path names | the values in the test | tests/unit/MPENAME.cut |
| TC-NAME-008 | Path names that are refused | the values in the test | tests/unit/MPENAME.cut |
| TC-NAME-009 | The longest path | the values in the test | tests/unit/MPENAME.cut |
| TC-NAME-010 | Nothing is left over from the call before | the values in the test | tests/unit/MPENAME.cut |

## Properties

- TC-NAME-P1: for random text, a path that is OK has only the characters
  above, doesn't start with `/` or `-` and has no `..`. (tests/property/JCLPROP.cbl)
