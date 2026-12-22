# Product

## What cobjcl is for

Companies left the HP 3000 with thousands of job streams, and the machine is
gone. cobjcl runs such a job where you are: to see what it does, to test the
programs it runs in CI, or to keep it running while something replaces it.

Who it's for: people moving off MPE/iX or looking after what was moved; people
with old jobs and no machine; anyone curious how batch work looked there. The
page lets them try before installing.

It aims at jobs that run COBOL programs on flat files. It says so when it
meets a command it doesn't know, and never skips one.

## How the repository is run

cobjcl was made from `cobolverse/cob_template`, and keeps its three goals:

1. **Easy for an agent to understand.** Facts live in `project.yaml` and are
   checked against the code, so they can't drift. `AGENTS.md` is the
   onboarding; skills are the procedures.
2. **Hard for an agent to break.** Architecture rules, protected paths,
   warnings-as-errors, pinned actions and the ruleset on `main` are enforced
   by tools, not by asking nicely.
3. **Straightforward to prove a change correct.** One command (`make validate`)
   runs what CI runs. Tests trace to spec cases, mutation testing shows the
   tests would catch wrong code, and every agent writes a run report.

## Out of scope

IBM JCL. MPE/iX security, accounting and scheduling. TurboIMAGE and VPLUS.
Interactive sessions. A COBOL compiler in the page.
