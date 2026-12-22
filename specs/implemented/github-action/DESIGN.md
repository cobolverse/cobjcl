# Design: github-action

A composite action. Everything after the installation is `bin/cobjcl-action`,
so it can be tested without GitHub. Inputs reach it as environment variables,
never pasted into a script. punchcard is pinned to a commit.
