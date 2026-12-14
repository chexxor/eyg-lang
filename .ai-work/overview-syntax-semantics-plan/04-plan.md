# 04 - Plan: target doc structure and work items

date: 2026-12-14 · goal: mxnqf1k7-a8slpp
Input to the next implementation goal/milestone. Sources: 01 (benchmarks P1-P8), 02 (O1-O10), 03 (G1-G10).

## 1. Proposed target structure

Principle: extend the mechanism that already works - frontmatter groups rendered by packages/website (O10) - do not invent a new navigation system. One Diataxis mode per document (P2). Two-way cross-references (P6).

Target map (new items marked NEW):

- Start here (tutorial + overview quadrant): first_program (T), NEW overview (E, G1/G10), writing_scripts (H), eyg_for_gleam_users (E), install_prebuilt (H), install_from_source (H)
- Language (syntax reference quadrant): syntax (R), builtins_reference (R), file_resolution (E), workspace_modules (H), json (H)
- NEW Semantics group: NEW ir-semantics reference (R, G4 incl. guarantees section G6), NEW implementer guide (H, G5); spec/README.md stays as the JSON-encoding reference and ir_suite.json stays the normative suite
- Effects: cli_effects_reference (R), advanced_effects (E), explore_the_file_system (H), modifying_text_files (H), http_fetch (H), locate_me (H)
- Tooling: cli (now grouped, W1), reading_error_messages (E+R), errors (R), writing_tests_with_aok (H), managing_signatories (H), pi_codemode_agent (grouped, W1)
- Integrations (6) and Embedding (2): unchanged

Hub: the root README becomes the positioning hub (P1 pattern) OR a guides hub page - decide in W2; the benchmark evidence favours a hub that states reader stages and links every doc with a one-line purpose.

## 2. Ordered work items

Sizes are relative estimates (S = under an hour of focused writing, M = half a day, L = one to two days). They are estimates, not measurements - writing time cannot be measured before the fact; the gate commands in section 4 are the verifiable part.

| # | work item | gaps | mode | size | depends on | done when |
| --- | --- | --- | --- | --- | --- | --- |
| W1 | fix navigation orphans: group cli.md, add frontmatter to pi_codemode_agent.md | G3 | - | S | - | every guide has group frontmatter; website nav shows all 30 |
| W2 | overview + hub page: what EYG is, why effects-only, audience, outcomes, non-goals, reading order, one-line purpose per doc | G1 G2 G10 G3 | E | M | - | outcomes and non-goals stated; hub links every guide; reading order declared (P5) |
| W3 | IR semantics reference: node taxonomy in prose, evaluation rules mirroring ir_suite.json rule by rule, effect algebra (handle/resume/shallow/Abort), guarantees section (identical vs runtime-variable), effects authority map | G4 G6 G7 | R | L | W2 (positioning only; content parallelisable) | every ir_suite rule family has a prose counterpart; ir_suite.json labelled normative; syntax.md/cli_effects_reference/advanced_effects cross-point to it |
| W4 | implementer guide: run ir_suite.json against an implementation, conformance bar, how runtimes declare effects, links to embedding guides and touch_grass | G5 | H | M | W3 | a fresh implementer can state the conformance bar from the page alone |
| W5 | aok package README matching fs/edit/option pattern | G8 | R | S | - | 6 of 11 packages have READMEs; aok's points at writing_tests_with_aok.md |
| W6 | relationship sentences: syntax.md and first_program.md each state their mode and division of labor (Racket pattern); reading order echoed | G3 G9 | - | S | W2 | the tutorial/reference relationship is declared in both files |
| W7 | DEFERRED - executable tour on the CLI (P7): trigger is W2+W3 landed and the operator wanting interactive pedagogy. Not part of the next goal. | - | - | - | - | - |

Suggested milestone shape for the next goal: M1 = W1+W5+W6 (navigation fixes, all S); M2 = W2 (overview/hub); M3 = W3+W4 (semantics axis, the serious gap). M1 and M2 are independent of M3.

## 3. What the next goal must NOT do

- Rewrite existing guides (diagnostics cluster is the strongest set; integrations are fine).
- Add a second syntax reference or split builtins docs - G9 says syntax content is complete.
- Push or publish (operator-only).
- Touch spec/ir_suite.json or spec/evaluation/ (AGENTS.md escalation rule) - W3 mirrors the suite, it does not change it.

## 4. Verification ideas for the next goal (verifiable, not vibes)

- every guide has group frontmatter: a one-line grep over guides/*.md (W1);
- hub links every guide: count check, 30 links vs 30 files (W2);
- ir_suite rule families vs W3 prose sections: a listing of the suite's rule ids with a matching-section column (W3) - the suite is the checker, per the repo's prefer-executable-truth rule;
- website build renders the new pages (packages/website);
- bin/agent/audit.sh passes if skills/AGENTS.md pointers move;
- each new page sits in exactly one Diataxis mode - checkable by reading its intro against 01-research-positioning.md section 1.

## 5. Handoff note

This plan is the input artifact. The next goal should quote W-items by id (W1-W6), keep the size estimates as estimates, and run the section-4 checks as its verification contract. All four artifacts (00-04) live in .ai-work/overview-syntax-semantics-plan/ on branch docs/overview-syntax-semantics-plan, based on refs/heads/chexxor at b56bc0e0.
