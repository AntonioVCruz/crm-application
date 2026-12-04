# Browser coverage and fixture boundaries

| Case | Outcome | Existing native overlap |
| --- | --- | --- |
| TC-01 | Login, empty Contacts destination and logout | Initial authentication smoke |
| TC-02 | Reject one invalid login, then accept valid credentials | UserBundle login feature |
| TC-03 | Persist Unicode contact names across creation, edit and reopening | Contact CRUD plus a Unicode variation |
| TC-04 | Reject an empty contact, then persist valid data | Contact CRUD |
| TC-05 | Reject malformed email, then persist a valid correction | Contact email persistence plus negative input |
| TC-06 | Cancel contact edits and reopen the original saved values | Contact CRUD |
| TC-07 | Read a contact/account relationship from both reopened records | Contact and account CRUD |
| TC-08 | Filter includes one fresh contact, excludes its neighbor, survives reload and resets | Contact grid and filter-state features |
| TC-09 | Persist task Open/In Progress/Closed/Open transitions | Task workflow feature |
| TC-10 | Persist 60s and edited 59s as formatted durations | Call logging feature plus duration boundary |

Four [teaching flows](guide-cases/README.md) cover contact lifecycle, account
rename, contact-group assignment and task reprioritization. They intentionally
overlap native coverage and do not count as additional primary coverage.
The value is exercising the assembled deployment through a real browser and
service boundary; this does not replace native Behat or assert a native coverage gap.

Write cases generate an `E2E` identity with twenty random letters. Contact
addresses use reserved `example.test`. Each case creates its own dependencies,
reopens records independently and deletes only its generated records. Dependent
contacts are removed before accounts or groups; filtering is reset before
contact deletion. The two default groups are preserved. No bulk deletion,
database reset, email delivery or shared preloaded business fixtures are used.

Login explicitly selects Remember me for the fixture's API-backed UI actions;
each flow logs out. The email collection needs scrolling and a descriptive AI
target; persistence checks use deterministic saved values. Native dropdown
keyboard navigation is guarded by visible selection and reopened saved values.
Recheck these fixture prerequisites on a different deployment.

Call-direction correction is excluded. A candidate save exception was observed
on the patched fixture, but unmodified-upstream reproduction and an application
fix are not established. No weakened assertions or application fix are included.
Primary call-duration editing remains active.

Sales channels, lead/opportunity pipelines, roles, external integrations,
calendar, import/export, mail delivery and production web-server behavior remain
outside this scope. Native test source was inspected; native Behat was not run.

Historical evidence: three unchanged local 14-case passes on the exact Phase 4
patched image, and hosted one-case smoke passes on the explicitly approved
fixture profile. Final current-source/release full-suite checks are recorded
separately in the contribution evidence. A changed revision/environment needs
its own evidence; individual passes cannot complete a full-scope reliability streak.
