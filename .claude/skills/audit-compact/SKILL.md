---
name: audit-compact
description: Run the concise INDO LEMON development audit and report for the latest phase. Use when the user types /audit-compact. Audit only: inspects and tests, does not modify code or start the next phase.
---

DEVELOPMENT AUDIT & REPORT

Act as a Senior Game Developer and QA Engineer.

Audit the latest completed development phase of INDO LEMON.

IMPORTANT:

- Do not implement new features.
- Do not modify code.
- Do not start the next phase.
- Inspect actual source code, not previous AI summaries.
- Run relevant tests whenever possible.
- Never invent test results or claim unverified work is complete.

1. COMPLETION CHECK

Review every requirement from the development phase.

Assign one status to each:

- COMPLETED
- PARTIALLY COMPLETED
- NOT COMPLETED
- FAILED
- NOT TESTED

Briefly explain each status.

2. TECHNICAL AUDIT

Inspect:

- Modified, created, and deleted files.
- Feature functionality.
- UI and interactions.
- Economy and progression formulas, if applicable.
- Save compatibility and migration.
- Existing feature regressions.
- JavaScript errors and performance issues.
- Ads and IAP functionality, if applicable.

Only inspect areas relevant to the current phase and its dependencies.

3. TESTING

Run relevant automated tests and simulations.

For economy-related changes, test:

- Hardcore: 6 taps/sec.
- Normal: 3 taps/sec.
- Casual: 1.5 taps/sec.
- Idle: minimal interaction.

Compare old and new results when baseline data exists.

Report actual results and failures. Mark untested items clearly.

4. REQUIRED REPORT

Produce a concise report with these sections:

1. EXECUTIVE SUMMARY
   What was accomplished.

2. TASK COMPLETION
   Each requirement and its status.

3. FILE CHANGES
   Modified, created, and deleted files.

4. IMPLEMENTATION
   What changed and how it works.

5. TEST RESULTS
   Tests performed, results, and failures.

6. SAVE & COMPATIBILITY
   Whether existing player data remains safe.

7. BUGS & RISKS
   Remaining issues classified as Critical, Major, or Minor.

8. UNFINISHED WORK
   Incomplete or unverified requirements.

9. FINAL VERDICT
   Choose one:

   - APPROVED: All required tasks verified.
   - APPROVED WITH ISSUES: Core requirements work, but non-critical issues remain.
   - NOT APPROVED: Important requirements are incomplete or failing.

10. NEXT PHASE READINESS
    State whether the project is ready for the next phase and explain why.

5. FINAL RULES

Be honest and evidence-based.

Do not hide failures.
Do not fabricate tests.
Do not claim features work without verification.
Do not modify anything during this audit.

Keep the report concise but include all important findings.

BEGIN AUDIT.
