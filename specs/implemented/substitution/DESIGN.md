# Design: substitution

Component: `lib`. `lib` programs don't call each other: each is compiled alone
by the unit tests, and the runner answers FINFO in the middle of an
expression. So this is a coroutine: `CSUB-POS` remembers where it was.
