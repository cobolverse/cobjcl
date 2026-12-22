# Design: expressions

Component: `lib` and two copybooks. No calls and no I/O.

Operator precedence with two stacks, in one pass. Recursive descent is the
other choice, and COBOL paragraphs can't recurse.

An operand that can't be had (undefined, division by zero) becomes a value of
type `E` with its status and column, and errors only when something uses it.
That is what makes `BOUND(X) AND X > 1` work without evaluating twice.

Risk: shared WORKING-STORAGE. The operator in hand is copied (WS-OP-CODE)
because text functions use the same scratch; TC-EXPR-005 and 012 mix them.
