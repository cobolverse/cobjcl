# Test cases: expressions

| ID | Case | Expected | Test |
|---|---|---|---|
| TC-EXPR-001 | Numbers in three bases | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-002 | Text in either quote, a doubled quote inside | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-003 | Variables, TRUE and FALSE | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-004 | JCW words | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-005 | What binds tighter | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-006 | Arithmetic | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-007 | Division by zero and results over 32 bits | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-008 | Comparisons of numbers | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-009 | Comparisons of texts | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-010 | Truth values | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-011 | Types that do not go together | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-012 | Joining and cutting text | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-013 | AND and OR look at the right side only if they must | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-014 | A syntax error names its column | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-015 | Number functions | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-016 | Text functions | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-017 | LFT, RHT, STR and RPT | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-018 | POS, ALPHA, NUMERIC and ALPHANUM | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-019 | Functions used wrongly | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-020 | How much can wait | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-021 | The longest texts and expressions | the values in the test | tests/unit/CIEXPR.cut |
| TC-EXPR-022 | Nothing is left over from the call before | the values in the test | tests/unit/CIEXPR.cut |

## Properties

- TC-EXPR-P1: `a + b * c` with random numbers, blanks and parentheses is what
  COBOL's COMPUTE says. (tests/property/JCLPROP.cbl)
- TC-EXPR-P2: any text at all gives a status from the table, an error has a
  column from 1 to 281 and leaves no value. (tests/property/JCLPROP.cbl)
