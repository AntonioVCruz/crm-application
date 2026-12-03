# testRigor CRM guide flows

These four runnable examples are additional to
the ten primary cases. They intentionally overlap Oro's native Behat coverage
and illustrate features available without sales channels or external services.

| Flow | CRM journey | testRigor technique |
| --- | --- | --- |
| [GF-01](<GF-01 Create find update and delete a contact.yaml>) | Create, find, update job title, reopen, delete contact | Generated data, stored values, nested rules, persisted values |
| [GF-02](<GF-02 Create rename and delete an account.yaml>) | Create, reopen, rename, reopen, delete account | Updated identity in cleanup; absence of the old name |
| [GF-03](<GF-03 Assign a contact to a test owned group.yaml>) | Create group, assign member contact, verify, remove both | Independent fixtures, relationships, dependent-first cleanup |
| [GF-04](<GF-04 Create reprioritize and delete a task.yaml>) | Create task, reopen, change priority, reopen, delete | Visible option selection and saved business values |

Read each YAML with its rules in `../rules/`; rule filenames are the commands.
For example, `orocrm-create-contact` nests navigation, filling and save rules;
the caller generates the data first. Every flow signs in/out independently and
reopens records through the list to verify persistence beyond the original form.

Use the root E2E README for environment/credentials. Supply
`guide-cases/*.yaml` with label `orocrm-guide`. The primary
`test-cases/*.yaml` glob deliberately excludes guides. Validate with all
`rules/*.yaml` supplied before approved execution. Labels `gf-01` through
`gf-04` select individual examples for debugging. Keep artifacts and credentials
outside the repository. Record this group's own three complete clean passes;
primary-suite evidence cannot certify these examples.

See [Phase 4 design](../PHASE4.md) for native overlap, pending control checks,
cleanup and proposed execution limits. After a failure, remove only that
execution's exact generated records; never bulk-delete CRM data.

Start with GF-01 and read each invoked rule in execution order. A YAML filename
is the case name; `customSteps` contains its commands, and a rule filename is
invoked as a command. `labels` selects the desired cases and their shared rules.
Keep repeated navigation, filling, reopening and cleanup in rules so a control
correction applies consistently to every caller.

For a first walkthrough, trace GF-01 through
[generated contact data](../rules/orocrm-new-contact-data.yaml),
[creation](../rules/orocrm-create-contact.yaml),
[reopening](../rules/orocrm-reopen-contact.yaml) and
[deletion](../rules/orocrm-delete-contact.yaml). The case changes Job Title only
after the first saved record is reopened, then reopens it again to check the new
value. This keeps the business journey readable while the nested rules contain
the detailed UI interactions.

Each flow generates its own identity and keeps it in stored values. Verify
business values after leaving and reopening the record: a save notification
alone cannot establish persistence. GF-02 deliberately updates the cleanup
identity after renaming. GF-03 removes the dependent contact before its group.
GF-04 checks a saved correction after reopening, rather than accepting only the
dropdown's visible selection.

The fixture's native dropdown required mouse/keyboard interaction. GF-04 moves
from Normal down to High in the Low/Normal/High list. It checks the visible
selection before saving and the persisted value after reopening. Recheck option
order on another deployment; retain both checks so a changed order fails clearly.

The fifth proposed guide, GF-05, remains in `../blocked-cases/` as a regression
candidate: saving a changed call direction throws an exception for its User
context in this fixture. It retains its assertions and is excluded from active
execution and reliability claims. See PHASE4.md for evidence and limits. The
primary suite still includes call creation and duration editing.

Oro's email collection needs scrolling and a descriptive AI target because its
input has no individual visible label. The saved email assertion remains
deterministic. Authentication selects the fixture's Remember me option for its
API-backed UI actions; each flow ends by signing out. These details describe
the verified fixture prerequisites and must be rechecked for another deployment.

Use the [testRigor language reference](https://testrigor.com/docs/language/)
for command syntax. A successful syntax check does not execute the browser.
For run results, inspect CLI exit status, JUnit and the run-level verdict;
`NotChanged` in step details compares with a previous run and is not a failure.
