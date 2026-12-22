# Design: file-names

Component: `lib`. The safety rule (only characters no shell treats specially)
is here and not in the caller, so there is one place to test it: TC-NAME-008
and the property.
