# Phase 4 coverage design

Status: **3/3 complete clean runs** of all ten primary
cases and four active guides. The target is achieved.
GF-05 remains a blocked candidate defect and is excluded from the active
scope. Historical Phase 3 evidence is preserved.

The user set the future reliability target to **three consecutive clean
full-scope runs** on 2026-12-02. Historical five-run evidence is preserved.
Any case, rule, variable, setting, app or environment change, or any failure,
resets the relevant streak. Individual debugging passes cannot complete a
full-suite streak. Case retries stay zero and execution stays sequential.
Three complete runs of the active 14-case set can establish both groups'
streaks together; each must include all ten primary cases and all four active
guides. GF-05 is preserved separately as a blocked regression.

## Primary suite

Ten primary cases are active, including the existing smoke. Reduce or replace a case
if browser development shows little added value or an unsupported dependency.

| Case | Required outcome | Native baseline / overlap |
| --- | --- | --- |
| TC-01 | Login, empty Contacts destination, logout | Historical Phase 3 journey; navigation now uses the shared rule |
| TC-02 | Reject one invalid login, then reach Contacts with valid credentials | Direct overlap with UserBundle `user_back_office_login.feature`; rejection followed by a valid control |
| TC-03 | Unicode contact names survive create, edit, navigation and reopen | ContactBundle `contacts_crud.feature` covers basic CRUD; Unicode round-trip is an additional variation |
| TC-04 | Reject empty contact, then save and reopen corrected data | Direct overlap with `contacts_crud.feature`; positive control prevents a reject-everything false pass |
| TC-05 | Reject malformed email, then persist correction | `contacts_crud.feature` covers email persistence; this adds a malformed-input variation, without claiming an exhaustive native coverage gap |
| TC-06 | Cancel edit, then reopen original saved contact | Direct overlap with `contacts_crud.feature` |
| TC-07 | Read a persisted contact/account association from both records | `contacts_crud.feature`, AccountBundle `crud_account.feature`; independent reopening and dependent-first deletion |
| TC-08 | Filter includes one fresh contact and excludes its neighbor; reload preserves filter; reset restores both | `contacts_grid.feature`, `filters_state_view.feature`; no preloaded fixtures |
| TC-09 | Task Open → In Progress → Closed → Open persists after navigation | TaskBundle `task_workflow.feature`; creates its own task |
| TC-10 | Call duration 60s → 00:01:00 and edited 59s → 00:00:59 persist | CallBundle `call_logging.feature`; conversion boundary plus reopening |

Native CRM bundles are under `vendor/oro/crm/src/Oro/Bundle`, tasks under
`vendor/oro/crm-task-bundle`, and calls under `vendor/oro/crm-call-bundle`.
The pinned image's source was inspected; native Behat was not executed.
Existing coverage means these cannot be presented as wholly new behavior
coverage. The proposed value is testRigor coverage of the assembled deployment.

Four active teaching flows live in [guide-cases](guide-cases/README.md).
They intentionally overlap native/application coverage and do not count toward
the ten primary cases. Guides need their own three complete clean runs before
being called reliable; primary passes do not certify them.

The fifth proposed guide, GF-05, is preserved in `blocked-cases/` with label
`orocrm-blocked`. In development run `CqFXDYaSuNahEBmQt`, the native control
changed Outgoing to Incoming, but saving threw `NoSuchPropertyException` for
`ac_contact_count_in` on `User`. The form handler attaches the call owner as a
context; the activity listener then reads contact-counter properties while
changing direction. Screenshots and redacted application logs are retained
privately. This is a candidate application defect on the patched local fixture,
not a confirmed unmodified-upstream regression. No fix or issue was published.
GF-05 retains its original business assertions and is excluded from active
globs, labels and reliability claims. Task priority and primary call-duration
coverage remain in scope. The requested guide ceiling is five, not a quota.

## Fixture ownership and cleanup

Every write case creates its own `E2E`-prefixed identity with twenty random
letters. Contact emails use reserved `example.test`. Variables belong to each
execution. Every case creates its dependencies; there is no case-order setup.
The inspected fixture has zero contacts, accounts, tasks, calls or sales channels.

Reopen rules leave the record and select its generated identity from the list.
Cleanup checks the current identity, deletes only that record through Oro's UI,
then revisits/reloads the list to check absence. TC-07 deletes its contact before
the account. GF-03 deletes its contact before the group. TC-08 clears its filter
before deleting both contacts. No bulk deletion, database writes, database reset
or email delivery is included.

End-of-test cleanup cannot run after a hard failure. Stop before another write
run; preserve generated identities and screenshots; inspect and remove only
those exact owned records through supported UI. Check filters/saved views too.
Record recovery separately from passes. Never hide leftovers by weakening
TC-01's empty-fixture check or resetting the database.

Login explicitly selects "Remember me on this computer". In the pinned fixture,
the same API-backed UI delete returned 404 without it and 204 with it; the exact
failed-probe record was then removed. This is a recorded authentication
prerequisite, not a claim that an upstream authentication defect was fixed.
Each flow logs out. Login without that option is outside the write-flow proof.

TC-02 makes one invalid attempt before its valid control. Check throttling
before execution and stop if the account is locked; never loop invalid attempts.
Password reset, mail delivery, user administration and role changes are excluded.

## Browser development

The existing isolated installer restored the app; record counts were checked
read-only. The browser runtime reported no available browsers. New steps use
shipped features, forms, translations and templates; rendered control matching
is checked through approved cloud runs. The email collection needs explicit
mouse scrolling and a descriptive AI target; saved email is checked after
reopening. Contact filtering uses the filter popup above the grid and its
individual reset control. Group assignment and dependent-first cleanup have
passed. Task priority uses the verified native option order and keyboard input;
workflow checks use the visible Task Flow state plus its available transition.
Cancellation, account relationships, negative forms and call-duration editing
have development passes. The final complete scope is still being verified.
Debugging and recovery runs remain separate from full-scope reliability evidence.

The fixture has zero sales channels. Native lead examples explicitly create a
channel. Lead qualification and opportunity pipelines are valuable follow-ups,
but channel provisioning, toggles and cleanup need verification first. They are
not covered here. External integrations, calendars, import/export and role
separation also remain outside scope.

## Approved cloud development scope

Suite: OroCRM `Fg7S3jy4qEzp6gC2Z`, Chrome desktop, intentionally public;
synthetic data only. Use existing protected `orocrmPassword`. Supply cases/rules
per run without run `--explicit-mutations`; preserve saved objects, settings
and visibility. Runtime overrides: `maximumNumerOfRetries: 0` and
`useParallelCombinator: false`. Validation's `--explicit-mutations` selects local
rules for parsing and does not replace suite content.

The user approved an initial ceiling of 24 sequential requests on 2026-12-02,
including debugging and cleanup. After two complete clean runs, the user
explicitly approved **one additional unchanged 14-case run**, making the total
ceiling **25**. The extension does not authorize further debugging or changed
inputs. A current group request executes ten primary or four guide cases.
Stop at the ceiling or a new capability boundary. Execution is authorized by
those conversation approvals.
Saved-suite replacement, publication and CI remain outside this scope.

On 2026-12-03 the user instructed continuation after the five-request recovery
proposal. The approved ceiling is now **30**: exact two-contact UI cleanup,
three fresh full 14-case runs and at most one diagnostic request. The fresh
runs use the prepared process-scoped idle-sleep guard and renewed localhost
certificate. GF-05 investigation is deferred until after Phase 5.

All 15 drafts passed strict syntax validation. Before running changed steps,
revalidate them and verify the idle suite, pinned app image, proxy identity and certificate.
The app still uses the separate Phase 2 compatibility patch and accepted local
Twig exception; it is not unmodified upstream. Do not reuse the historical
five-run/TC-01-only coordinator. Freeze/hash both groups and shared rules before
final streaks; a shared-rule change invalidates both groups' earlier streaks.
<!-- phase4-evidence -->

## Complete-run evidence

| Run | CLI | JUnit cases / failures / skips | Cloud verdict |
| --- | --- | --- | --- |
| [BBNAXWYn2GQcqwJAq](https://app.testrigor.com/test-suites/Fg7S3jy4qEzp6gC2Z/runs/BBNAXWYn2GQcqwJAq) | 0 | 14 / 0 / 0 | Finished, success |
| [JhBn3mRuK9h79BCEc](https://app.testrigor.com/test-suites/Fg7S3jy4qEzp6gC2Z/runs/JhBn3mRuK9h79BCEc) | 0 | 14 / 0 / 0 | Finished, success |
| [EZ7v4PJWCr6b9f4Zz](https://app.testrigor.com/test-suites/Fg7S3jy4qEzp6gC2Z/runs/EZ7v4PJWCr6b9f4Zz) | 0 | 14 / 0 / 0 | Finished, success |

Streak: **3/3** on identical runtime inputs. Each run contains
14 active cases, zero retries, zero failures/skips and verified cleanup.
Phase 4 target achieved. Phase 5 has not started.

The source remains the pinned Phase 2 patched fixture; this does not establish
unmodified upstream or other-browser verification. GF-05 is excluded.
