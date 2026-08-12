# Rebuild decisions

Answers from the product interview. Supersedes assumptions in the earlier rebuild plan where they conflict.

Source for programme facts is the manual corpus (dumped on the Mac Mini via `node scripts/dump-content.mjs`) plus this interview.

---

## D1 — No check-off culture. Three registers instead.

**Decided.** The app is a companion, not a compliance tracker. No streak, no score, no notification about a miss.

The rule of life is presented in **three registers**:

| Register | Contents | Interaction |
|----------|----------|-------------|
| **Daily routine** | Morning kneeling, Holy Hour (silence, intercession, scripture and memorisation), cold shower, nightly examen | Presented, not checked |
| **Weekly routine** | Fast days (per personal rule), exercise three times, weekly meeting | Presented, not checked |
| **Paedia one-offs** | Pre-day-1 setup, three possessions given away, memorisation passage by day 30, gospel preached by day 60, opening statement, exit statement, day 91 plan | **Checkable** |

Only one-offs carry a checkbox. Daily and weekly items are well-formatted expectations at the right time.

## D2 — Decide early, follow through later.

**Decided.** During Prepare the app interviews each participant for their commitments (food option and days/meals, giving destination, intercession schedule, memorisation passage, etc.). The daily view then reflects *their* choices.

Reminders stay in the daily view for v1. Push notifications are a later option.

## D3 — Lord's Day relaxation is a group decision on a fairness rota.

**Decided.** One ascetic discipline is relaxed each Lord's Day; the whole group relaxes the same one. The right to choose cycles on a rota. Manual override at the weekly meeting for events (e.g. a wedding → relax alcohol).

## D4 — Abstentions are stated, never tracked.

**Decided.** Prohibitions appear as a quick reference in the daily view, day-aware and personalised (e.g. no meat on a chosen fast day). Never tracked.

## D5 — Deadline-bearing commitments get gentle time awareness.

**Decided.** Soft awareness around pre-day-1 setup and memorisation-passage timing. No nagging about missed deadlines.

## D6 — Private by default. Nothing reaches leadership through the app.

**Decided, cross-cutting.** All participant data is private unless explicitly stated otherwise.

**Exception:** the **opening statement is shared with the group.**

Everything else stays with the participant. Weekly meetings are the forum for sharing. The app must state this explicitly. Facilitator overview and shared memorisation summaries from the old app are **dropped**. Firestore defaults to owner-only reads.

## D7 — Inline the daily reading. Most days have nothing else.

**Decided.** Priority is the reading reference at the top of each `Reflection`.

| Days | `Reflection` contents |
|------|----------------------|
| 1–24 | Full written reflections (270–736 words) |
| 25 | 6 words |
| 26–89 | **Two words — the reading reference only** |
| 90 | 5 words |

For 66 of 90 days the inlined passage is the only substantive content. Accepted as-is.

## D8 — Chapter-only references expand; they do not clutter the reflection.

**Decided.** Full chapter available via expand-in-place or a dedicated chapter reader with a clear return path. Verse ranges stay inline.

## D9 — The app supports partial content indefinitely.

**Decided.** Missing reflections/questions are not filled in by us. Days without them simply omit those sections. Leadership is writing toward 90 slowly; content presence is per-day and dynamic for years.

## D10 — Cohort variables extracted from prose; admin stays as-is.

**Decided.** Short term: checklist in [COHORT_VARIABLES.md](COHORT_VARIABLES.md). Longer term: structured data and likely drop Retool.

## D11 — No meeting-share rota in the app.

**Decided.** Weekly liturgy is led by the leader; who shares is their call. Distinct from the Sabbath relaxation rota (D3), which the app does hold.

## D12 — The app does not mediate the mainstay relationship.

**Decided.** Daily mainstay review stays on WhatsApp / in person / phone. App stays out.

## D13 — Guided writing for the three statements; only opening statement mandatory.

**Decided.**

| Artifact | Status | Notes |
|----------|--------|-------|
| Opening statement | **Mandatory** | Shared with the group |
| Exit statement | Optional | Historic archive for multi-year participants |
| Day 91 plan | Optional | Guided writing |

**Build-as-you-go:** from daily reflection, save a thought toward exit statement or day 91 plan.

## D14 — Prayer schedule seeded from the manual, personally chosen.

**Decided.** Manual themes are suggestions. Optional Prepare task to set a personal schedule, pre-populated and editable.

## D15 — Application is email / Google Form for now.

**Decided.** No in-app application form yet. Prepare terminates in mail to Josh or a link to his Google Form (link TBD).

## D16 — Discernment questions drive Journey 1.

**Decided.** Source: [paedia-discernment-questions.pdf](paedia-discernment-questions.pdf).

The ten questions (vision, personal need, help needed, practical considerations, questions for Josh, willingness to submit, anticipated challenges, tension in the brotherhood, readiness of heart, trust in mainstay pairings) are the Discern self-assessment.

Privacy note in the document matches D6: answers shared only with Caitlin and Josh except in safety-critical exceptional circumstances. Phone follow-up after submission.

## D17 — Lord's Day timing stays out of the app.

**Decided.** Lord's Day is flexible per person (typically Saturday or Sunday; e.g. Friday night → Saturday night for 24 hours). Do **not** force a cohort-wide or per-user schedule into the UI — that would turn people off.

Optional Wednesday/Thursday “plan your Sabbath” nudge: **deferred** — not v1. No hours stored, no enforcement.

This revises the earlier assumption that Lord's Day weekday/hours were required cohort variables. The **relaxation rota (D3)** remains in-app; the **clock** does not.

## D18 — Live cohort is the men's group; calendar can be sparse.

**Decided.** Only the men's programme is live. Culture there is WhatsApp-led; the app calendar can stay empty and gain events over time.

**Live men's dates (as of Aug 2026):**

| Milestone | Date |
|-----------|------|
| Current progress | ~day 65–66 |
| Day 90 | **6 September 2026** |
| Exit statement night | **26 September 2026** |

The women's 2026 calendar in the manual is complete; the men's "The dates" section is largely empty and that is acceptable for now. New programmes get a manual setup checklist (see [COHORT_VARIABLES.md](COHORT_VARIABLES.md)).

## D19 — Stay in this repo. Apple first. Web ships with Apple to staging.

**Decided.**

| Scope item | Decision |
|------------|----------|
| Repository | **This repo** — `Roundtable-Design/paedia` (hard fork of approach, not a new GitHub repo) |
| Mobile priority | **Apple / TestFlight first** — unblock the expired Developer account; that is the critical path |
| Web | Ships **when the Apple app ships**, deployed to **`staging.paedia.co`** |

---

## Still open

- Josh's application email / Google Form link (not needed until Prepare ships)
- Exact shape of expand vs chapter-reader for D8 (design pass, Phase 1)
