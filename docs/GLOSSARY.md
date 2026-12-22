# Glossary

**88-level (condition name).** A named value of a data item:
`88 CEXP-OK VALUE "00"` lets code say `IF CEXP-OK` and
`SET CEXP-OK TO TRUE`.

**Agent run report.** A JSON record of what an agent did in one task
(`agent-runs/`, `docs/OBSERVABILITY.md`).

**cobc.** The GnuCOBOL compiler. It translates COBOL to C and calls a C compiler.

**cobcov.** cobolverse's COBOL coverage tool.

**Component.** A directory of code with declared dependencies, in
`project.yaml: architecture.components`.

**Copybook.** A file of COBOL source pulled in with `COPY NAME.`; here, the
record layouts that programs share (`src/copy/*.cpy`).

**CARS.** The cobolverse AI Repository Standard (`STANDARD.md`).

**cutlass.** cobolverse's COBOL unit test framework (`third_party/cutlass`).

**Equivalent mutant.** A code change no input can detect (`x > 9` vs `x >= 9`
when `x` is always even); not counted in the mutation score.

**Eval.** A task with an objective grade, for measuring agents on this repo
(`evals/`, `docs/AGENT-EVALS.md`).

**Fixed format.** Classic COBOL layout: columns 1-6 sequence numbers, 7 an
indicator (`*` comment, `-` continuation), 8-72 code, 73+ ignored.

**Golden test.** Compares a program's whole output with a saved file.

**LINKAGE SECTION.** The data a subprogram receives from its caller
(`PROCEDURE DIVISION USING ...`).

**Mutation score.** Killed mutants / (killed + survived).

**Paragraph.** A named block of COBOL statements, run with `PERFORM`.

**PIC (PICTURE).** A field's type and size: `PIC 9(4)` is four decimal digits,
`PIC X(32)` 32 characters. Values that don't fit are truncated silently.

**Property test.** Checks an invariant over many random inputs.

**Protected path.** A path agents may not change without a person's approval
(`project.yaml: protected_paths`).

**Reference modification.** A substring: `CEXP-TEXT(5:1)` is the 5th
character (1-based).

**Spec / test case ID.** A spec in `specs/` lists cases like `TC-EXPR-007`;
the test proving a case names it.

**Subprogram.** A COBOL program run with `CALL`, ending in `GOBACK`.

## HP 3000 words

**Account, group.** Where files live: `PAY.DATA.ACME` is file PAY in group
DATA of account ACME.

**Back reference.** `*NAME`: the file that the file equation for NAME says.

**CIERROR.** The number of the last error of the command interpreter.

**File equation.** `FILE EMPIN=EMPWK51.DATA`: when a program opens EMPIN, it
gets EMPWK51.DATA.

**Flushed.** What happens to the rest of a job after an error.

**JCW, job control word.** A number from 0 to 65535 that programs set to say
how it went. From 32768 (FATAL) on, it went badly.

**MPE/iX.** The HP 3000's operating system. HP stopped supporting it in 2010.

**Spool file.** Output waiting for a printer.

**$STDLIST.** The job's listing. `$STDIN` is its input, `$NULL` nothing.

**$NEWPASS, $OLDPASS.** The temporary file a compiler writes, and its name once
written.

**Stream.** To submit a job; also the file with the jobs.
