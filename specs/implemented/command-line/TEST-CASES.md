# Test cases: command-line

| ID | Case | Expected | Test |
|---|---|---|---|
| TC-CMD-001 | A command alone, any case, blanks around it | the values in the test | tests/unit/CIPARSE.cut |
| TC-CMD-002 | Parameters with commas, semicolons and keys | the values in the test | tests/unit/CIPARSE.cut |
| TC-CMD-003 | No blanks needed where a parameter can start | the values in the test | tests/unit/CIPARSE.cut |
| TC-CMD-004 | A separator at the end starts nothing | the values in the test | tests/unit/CIPARSE.cut |
| TC-CMD-005 | Quotes keep blanks, separators and = signs | the values in the test | tests/unit/CIPARSE.cut |
| TC-CMD-006 | A quote that never closes | the values in the test | tests/unit/CIPARSE.cut |
| TC-CMD-007 | Keys | the values in the test | tests/unit/CIPARSE.cut |
| TC-CMD-008 | Twenty parameters fit, more do not | the values in the test | tests/unit/CIPARSE.cut |
| TC-CMD-009 | A long first word is a program, not a command | the values in the test | tests/unit/CIPARSE.cut |
| TC-CMD-010 | Up to the last of 280 columns | the values in the test | tests/unit/CIPARSE.cut |

## Properties

- TC-CMD-P1: up to 20 random words joined with `;` and blanks split into those
  words. (tests/property/JCLPROP.cbl)
