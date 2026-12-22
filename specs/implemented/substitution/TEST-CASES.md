# Test cases: substitution

| ID | Case | Expected | Test |
|---|---|---|---|
| TC-SUB-001 | A command without ! stays as it is | the values in the test | tests/unit/CISUBST.cut |
| TC-SUB-002 | !NAME: text, numbers, TRUE and FALSE | the values in the test | tests/unit/CISUBST.cut |
| TC-SUB-003 | !{NAME} where a letter follows | the values in the test | tests/unit/CISUBST.cut |
| TC-SUB-004 | A name that is not a variable | the values in the test | tests/unit/CISUBST.cut |
| TC-SUB-005 | Pairs of ! are one ! | the values in the test | tests/unit/CISUBST.cut |
| TC-SUB-006 | A ! that refers to nothing stays | the values in the test | tests/unit/CISUBST.cut |
| TC-SUB-007 | ![ ] asks the caller for its value | the values in the test | tests/unit/CISUBST.cut |
| TC-SUB-008 | Brackets in quotes do not close it | the values in the test | tests/unit/CISUBST.cut |
| TC-SUB-009 | The longest command | the values in the test | tests/unit/CISUBST.cut |
| TC-SUB-010 | Every variable can be named | the values in the test | tests/unit/CISUBST.cut |

## Properties

- TC-SUB-P1: text without a `!` comes out unchanged. (tests/property/JCLPROP.cbl)
- TC-SUB-P2: a value of any 200 characters, a reference among them, comes
  through whole and isn't read again. (tests/property/JCLPROP.cbl)
