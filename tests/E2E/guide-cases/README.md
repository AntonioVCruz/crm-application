# Teaching flows

These four flows supplement the ten primary cases and deliberately overlap
native application coverage:

| Flow | Outcome |
| --- | --- |
| GF-01 | Create, find, update, reopen and delete a contact |
| GF-02 | Create an account, rename it, reopen it and delete the renamed identity |
| GF-03 | Assign a contact to a generated group, reopen the assignment and clean up dependent-first |
| GF-04 | Reprioritize a task, reopen the saved priority and delete it |

The shared rules contain navigation, fixture preparation, reopening and exact
record cleanup. Each case retains the business assertions so the outcome is
readable. Generated identities belong to the execution; no case-order setup is
needed. A save notification or visible dropdown selection alone does not prove
persistence. Every change is checked after independently reopening the record.

GF-05 is excluded from this proposal because its direction-change save failed
with a candidate application exception. It remains preserved in the original
demonstration and private evidence; no application fix is proposed here.
