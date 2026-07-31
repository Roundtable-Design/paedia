# Paedia feature prioritisation — RICE assessment

**Version:** 1.1 · **Date:** 2026-07-31  
**Scope:** RICE scoring for proposed product features to guide sequential planning.  
**Baseline assumption:** ~500 monthly active users (MAU) unless analytics show otherwise.

---

## How to use this document

1. Pick the next feature from the ranked list (or override with product policy).
2. Open a dedicated implementation plan for that feature only.
3. After shipping, update the **Status** column and recalculate RICE if reach/effort changed.

**RICE formula:** `(Reach × Impact × Confidence) ÷ Effort`

| Dimension | Definition |
|-----------|------------|
| **Reach** | Users affected per quarter (estimated from 500 MAU baseline) |
| **Impact** | Per-user value: 3 = massive, 2 = high, 1 = medium, 0.5 = low, 0.25 = minimal |
| **Confidence** | 0.25–1.0 — certainty about reach, impact, and effort estimates |
| **Effort** | Person-months at ~15 hrs/week solo dev (1 week ≈ 0.25 PM) |

---

## Product context

Paedia is a **90-day Christian discipleship programme** delivered as a Flutter app (web, iOS, Android) with Firebase backend and Retool CMS.

| Area | Current state |
|------|----------------|
| Daily loop | Today tab — reflections, copy, PDF export |
| Groups | Community tab — roster, two editable key dates; no Zoom link, no ICS |
| Manuals | Participant + accessory; fuzzy search **per manual** (not unified) |
| Memorization | Scripture memorization feature in progress (onboarding, drills, library) |
| Solo users | Allowed — group membership optional |
| Content | Retool → Firestore; app read-only on `days` / manuals |
| Admin | Group create blocked in client rules; Rowy/Admin SDK for ops |
| Typography | Inter via Google Fonts + system fallbacks; reading surfaces still uneven |

**Already shipped (Phase A):**

- Universal copy/paste — per-section + copy-all on reflections and manuals
- PDF tomorrow + Kindle/e-reader help dialog

See [REVAMP_STRATEGY.md](./REVAMP_STRATEGY.md) for architecture and migration context.

---

## RICE scorecard (ranked)

| Rank | Feature | R | I | C | E (PM) | **RICE** | Status |
|------|---------|---|---|---|--------|----------|--------|
| 1 | Zoom / conference one-click join | 300 | 2.0 | 0.90 | 0.15 | **3,600** | Not started |
| 2 | Application link (non-group users) | 75 | 2.0 | 0.90 | 0.10 | **1,350** | Minimal empty state |
| 3 | Cross-manual unified search | 180 | 1.5 | 0.90 | 0.20 | **1,215** | Per-manual search only |
| 4 | Group key dates — calendar + list + ICS | 280 | 2.0 | 0.85 | 0.50 | **952** | ~40% done |
| 5 | **Manual practice reminders** (costly obedience, week-to-week) | 350 | 2.0 | 0.70 | 0.75 | **653** | Considering |
| 6 | Undo snackbar (field changes) | 200 | 1.0 | 0.85 | 0.35 | **486** | Not started |
| 7 | Mobile app download nudge | 120 | 1.0 | 0.80 | 0.20 | **480** | Not started |
| 8 | **Complete typography reset** | 500 | 1.0 | 0.70 | 0.80 | **438** | Considering |
| 9 | Day image ranges | 500 | 0.5 | 0.70 | 0.40 | **437** | Blocked on CMS |
| 10 | Reflection search + bookmarks + questions | 250 | 1.5 | 0.75 | 0.75 | **375** | Not started |
| 11 | Require group membership | 500 | 1.0 | 0.50 | 0.75 | **333** | Not started |
| 12 | Redesign daily interactions | 450 | 2.0 | 0.50 | 2.00 | **225** | ~55% done |
| 13 | **Gospel-sharing module** (testimony + Spirit prompts) | 280 | 2.5 | 0.55 | 2.00 | **193** | Considering |
| 14 | Better onboarding (Lectio 365–style) | 125 | 2.0 | 0.65 | 1.00 | **163** | Functional baseline |
| 15 | YouVersion Bible API / reader | 400 | 1.5 | 0.40 | 2.00 | **120** | Not started |
| 16 | Redesign manuals | 200 | 1.0 | 0.55 | 1.00 | **110** | ~65% done |
| 17 | CMS image upload backend | 500 | 1.0 | 0.55 | 3.00 | **92** | Not started |
| 18 | Admin group creation + roles | 150 | 2.0 | 0.60 | 2.00 | **90** | Admin-only today |
| 19 | Platform-native styling | 500 | 0.5 | 0.45 | 3.00 | **38** | Unified theme today |
| — | Universal copy/paste | 450 | 2.0 | 0.95 | 0.50 | **1,710** | **Shipped** |
| — | PDF tomorrow + Kindle help | 80 | 1.5 | 0.90 | 0.15 | **720** | **Shipped** |
| — | Scripture memorization | 300 | 2.5 | 0.70 | 2.50 | **210** | **In progress** |

> **Gospel-sharing is a strategic bet:** raw RICE is **193** because full-module effort is high. Impact is programme-defining. An MVP (prompt packs + journal only) would land nearer **~390** (R280 × I2.0 × C0.70 ÷ E1.0) — prefer that cut before a full curriculum shell.

---

## Feature deep dives

### Zoom / conference one-click join — RICE 3,600

**Problem:** Weekly group meetups are central; no meeting URL on group documents today.

**Codebase:** [`lib/features/community/community_screen.dart`](../lib/features/community/community_screen.dart), [`lib/data/models/group.dart`](../lib/data/models/group.dart). No `meetingUrl` field.

**Schema gap:**

```json
groups/{id}: {
  "meetingUrl": "https://zoom.us/j/...",
  "meetingLabel": "Weekly meetup"
}
```

**Pros:** Small diff; `url_launcher` in stack; provider icon detection (Zoom/Meet/Teams).  
**Cons:** Edit permissions (any member vs leader); link rot.  
**Effort:** ~3 days · **Dependencies:** Retool/Rowy field, optional rules refinement.

---

### Application link for non-group users — RICE 1,350

**Problem:** Community empty state is a dead end — no application form or mailto link.

**Codebase:** [`community_screen.dart`](../lib/features/community/community_screen.dart) lines 54–61.

**Pros:** Quick win — `app_config` Firestore doc or env URL + CTA buttons.  
**Cons:** Open sign-up policy; manual staff process unless Resend/Functions added later.  
**Effort:** 1–2 days.

---

### Cross-manual unified search — RICE 1,215

**Problem:** Search exists per manual; hub has no single search bar across both.

**Codebase:** [`lib/shared/utils/manual_search.dart`](../lib/shared/utils/manual_search.dart), [`lib/shared/widgets/manual_sections_list.dart`](../lib/shared/widgets/manual_sections_list.dart), [`lib/features/manuals/manual_hub_screen.dart`](../lib/features/manuals/manual_hub_screen.dart).

**Pros:** Reuse fuzzy search; no schema/rules changes.  
**Cons:** Tag results with manual source; two Firestore streams.  
**Effort:** 3–5 days.

---

### Group key dates — calendar, list, ICS — RICE 952

**Problem:** Two fixed key dates editable as a list; no calendar view or add-to-calendar export.

**Codebase:** [`GroupKeyDate`](../lib/data/models/group.dart), [`groups_repository.dart`](../lib/data/repositories/groups_repository.dart), [`community_screen.dart`](../lib/features/community/community_screen.dart).

**Pros:** Model and save path exist (~40% done); ICS can be client-generated.  
**Cons:** Sparse with only two labels; timezone handling; **proposed rules in `firestore.rules.proposed` would break member edits** if deployed without field-scoped rules.  
**Effort:** 1–2 weeks.

---

### Manual practice reminders — RICE 653 *(new)*

**Problem:** The manuals ask for costly, long-horizon obedience (e.g. **give away something costly**) that is easy to read once and never revisit. Users like Louis need gentle, week-to-week reminders so formation practices don’t die after the reflection day that introduced them.

**Idea sketch:**

- Surface a curated set of **manual practices** (not every section — the costly / ongoing ones)
- Week-to-week reminders (local notifications + in-app “this week’s practice”)
- Optional check-in: done / deferred / journal a sentence
- Deep-link back into the relevant manual section

**Pros:** Content already exists in manuals; high formation impact; pairs with notification infrastructure already in the app.  
**Cons:** Need editorial curation of which practices get reminders; avoid nagging; timezone + cohort week math.  
**Effort:** ~2–3 weeks for MVP (curated list + weekly nudge + status).  
**Dependencies:** Notification permission UX; optional Firestore `users/{uid}/practices/{id}` for sync across devices.

**Schema gap (optional):**

```json
users/{uid}/practices/{practiceId}: {
  "manualSectionId": "...",
  "title": "Give away something costly",
  "cadence": "weekly",
  "status": "active" | "done" | "paused",
  "lastRemindedAt": "...",
  "lastCheckedInAt": "..."
}
```

---

### Undo snackbar — RICE 486

**Problem:** Profile and group edits save without revert; accidental changes are permanent.

**Codebase:** Debounced save in [`profile_screen.dart`](../lib/features/profile/profile_screen.dart); immediate save in [`groups_repository.dart`](../lib/data/repositories/groups_repository.dart).

**Pros:** Material `SnackBar` with action; snapshot pre-write client-side.  
**Cons:** Scope “all fields” is broad; concurrent edits; debounce interaction on profile.  
**Effort:** Start with group key dates + profile (~1 week).

---

### Mobile app download nudge — RICE 480

**Problem:** Web users on mobile devices are not guided to the native app.

**Codebase:** [`profile_screen.dart`](../lib/features/profile/profile_screen.dart); web deployed via Vercel.

**Pros:** Isolated profile card; `kIsWeb` + user-agent detection.  
**Cons:** Must not nudge installed users; needs store URLs.  
**Effort:** 1–3 days (web banner) to 1 week (deep links + dismiss persistence).

---

### Complete typography reset — RICE 438 *(new)*

**Problem:** Brand and reading experience still feel inconsistent — Inter everywhere, mixed hierarchy between reflections HTML, manuals, chrome, and memorization. A **complete typography reset** would redefine display / reading / UI type as one composition system (not a one-off font swap).

**Idea sketch:**

- Distinct **display** face for brand moments (hero, day titles) vs **reading** face for long-form scripture/reflections vs **UI** face for controls
- Tokenised type scale in [`paedia_theme.dart`](../lib/shared/theme/paedia_theme.dart) / tokens — sizes, line-height, measure, weight roles
- Audit HTML content views (`HtmlContentView` / manuals / reflections) so CMS HTML inherits the reading theme
- Drop default-stack feel; keep web font loading + fallbacks intentional

**Pros:** Touches every screen; raises perceived quality before store release; compounds with daily/manual redesign.  
**Cons:** Design-led (pick faces carefully); regression risk on HTML content; web font FOIT/FOUT.  
**Effort:** ~2–3 weeks including content-surface pass.  
**Note:** Prefer this **before** or **with** “redesign daily interactions” so those screens aren’t restyled twice.

---

### Day image ranges — RICE 437

**Problem:** One illustration URL per day; content team wants thematic ranges (e.g. days 1–10).

**Codebase:** `days.Illustration` in [`days_record.dart`](../lib/backend/schema/days_record.dart); [`day_illustration.dart`](../lib/shared/widgets/day_illustration.dart) behind experimental flag.

**Pros:** Fewer assets; better art direction.  
**Cons:** **Depends on CMS upload backend** or Retool schema change.  
**Effort:** ~1 week after CMS.

---

### Reflection search + bookmarks + questions callout — RICE 375

**Problem:** No search across 90 days; no bookmarks; questions buried in accordion sections.

**Codebase:** [`reflections_screen.dart`](../lib/features/reflections/reflections_screen.dart); reuse patterns from [`manual_search.dart`](../lib/shared/utils/manual_search.dart).

**Pros:** Questions callout is a small visual win; bookmarks drive re-engagement.  
**Cons:** 90-day corpus is small for search; bookmarks need Firestore schema + rules.  
**Effort:** Questions **S** · Bookmarks **M** · Search **M**.

**Schema gap:**

```json
users/{uid}/bookmarks/{dayNumber}  // or bookmarkedDays: number[]
```

---

### Require group membership — RICE 333

**Problem:** Solo users can run the full programme; product model is small-group discipleship.

**Codebase:** Router in [`nav.dart`](../lib/flutter_flow/nav/nav.dart) gates gender + start date only.

**Pros:** Aligns product with group model.  
**Cons:** Breaking change; needs assignment flow first; may require rules changes on `days`.  
**Effort:** 1–2 weeks app-only; longer with content gating.  
**Dependencies:** Application link (#2) and/or admin group creation (#18).

---

### Redesign daily interactions — RICE 225

**Problem:** Today tab is functional but not competitive with reference apps (e.g. Lectio 365).

**Codebase:** Rewritten [`reflections_screen.dart`](../lib/features/reflections/reflections_screen.dart) (~55% of vision).

**Pros:** Core product surface; highest differentiation potential.  
**Cons:** Subjective design; large regression risk; overlaps reflection search/bookmarks.  
**Effort:** 2–4+ weeks · **Confidence low** without mocks.  
**Related:** Do **typography reset** first so this work lands on the final type system.

---

### Gospel-sharing module — RICE 193 *(new)* · strategic bet

**Problem:** Participants finish content about faith but lack a guided place to **practice sharing the gospel** — processing their testimony, listening for the Spirit, and rehearsing what to say.

**Idea sketch:**

1. **How to share the gospel** — short teaching module / steps (can start as curated manual-linked content)
2. **Process your testimony** — structured prompts (before / encounter / after; 3-minute version; written → spoken)
3. **“What are you saying to me, Holy Spirit?”** — recurring reflective prompt with journal capture
4. **Practice loop** — optional accountability share with group member later

**Pros:** Directly serves Paedia’s mission; differentiates from generic devotion apps; natural companion to manuals + community.  
**Cons:** Needs pastoral/content design, not just UI; larger surface; confidence lower until prompts are drafted.  
**Effort:** ~2 person-months for a full module; **MVP (~1 PM):** prompt packs + local journal + weekly Spirit question, linked from Manual/Today.  
**MVP RICE (approx.):** ~390 — prefer shipping MVP before full curriculum UI.

**Schema gap (MVP):**

```json
users/{uid}/gospelJournal/{entryId}: {
  "promptId": "holy_spirit_today",
  "promptText": "What are you saying to me, Holy Spirit?",
  "body": "...",
  "createdAt": "..."
}
```

---

### Better onboarding — RICE 163

**Problem:** 3-step stepper works but lacks polish and programme narrative.

**Codebase:** [`onboarding_screen.dart`](../lib/features/auth/onboarding_screen.dart), [`login_screen.dart`](../lib/features/auth/login_screen.dart).

**Pros:** Improves week-1 retention for new cohorts (~25% MAU/quarter).  
**Cons:** Design-heavy; order relative to group gating matters.  
**Effort:** ~2–4 weeks with design.

---

### YouVersion Bible API — RICE 120

**Problem:** Scripture is static CMS HTML; no linked Bible reader.

**Pros:** Richer reading experience.  
**Cons:** **API licensing/partnership unknown**; duplicates curated content; large new UI.  
**Effort:** 2+ weeks · **Confidence 0.40**.

---

### Redesign manuals — RICE 110

**Problem:** Manuals work (search, accordions, copy) but long reads need navigation polish.

**Codebase:** [`manual_hub_screen.dart`](../lib/features/manuals/manual_hub_screen.dart), [`manual_sections_list.dart`](../lib/shared/widgets/manual_sections_list.dart) (~65% done).

**Effort:** ~2 weeks · Lower ROI vs cross-manual search.  
**Related:** Typography reset improves manuals without a full redesign.

---

### CMS image upload backend — RICE 92

**Problem:** Retool is sole CMS; no in-repo upload pipeline for day illustrations.

**Codebase:** Profile upload in [`user_repository.dart`](../lib/data/repositories/user_repository.dart); [`firebase/STORAGE_CORS.md`](../firebase/STORAGE_CORS.md).

**Pros:** Strategic Retool migration start.  
**Cons:** Multi-month — Functions, admin auth, Storage rules, workflow change.  
**Effort:** 2–3+ person-months.

---

### Admin group creation + roles — RICE 90

**Problem:** Groups created only via Console/Rowy/Admin SDK; no in-app roles.

**Codebase:** [`firestore.rules`](../firebase/firestore.rules) `groups` create: false; [`seed-test-group-admin.mjs`](../scripts/seed-test-group-admin.mjs).

**Effort:** 2+ person-months · **Blocks scalable group gating.**

---

### Platform-native styling — RICE 38

**Problem:** Unified theme hardcodes iOS scroll physics for all platforms ([`paedia_theme.dart`](../lib/shared/theme/paedia_theme.dart)).

**Pros:** Premium native feel (Liquid Glass, Material You).  
**Cons:** 3× maintenance; brand fragmentation.  
**Effort:** 2–3+ person-months · Keep behind experimental flags.  
**Note:** Distinct from **typography reset** — native chrome ≠ reading type system.

---

### Scripture memorization — RICE 210 *(in progress)*

**Problem:** Scripture stays on the page; users don’t embed it.

**Status:** Feature largely built (onboarding, library, drills, grading API) on `staging`. Finish polish + ship rather than re-prioritise as net-new.

---

## Recommended planning waves

```mermaid
flowchart LR
  subgraph wave1 [Wave 1 - Quick wins]
    Z[Zoom join]
    A[Application link]
    S[Cross-manual search]
  end
  subgraph wave2 [Wave 2 - Community + formation]
    K[Key dates + ICS]
    P[Manual practice reminders]
    U[Undo snackbar]
    M[Mobile app nudge]
  end
  subgraph wave3 [Wave 3 - Craft + engagement]
    T[Typography reset]
    Q[Questions callout]
    B[Bookmarks + reflection search]
    O[Onboarding polish]
  end
  subgraph wave4 [Wave 4 - Mission modules]
    Gosp[Gospel-sharing MVP]
    Mem[Memorization ship]
    D[Daily redesign]
  end
  subgraph wave5 [Wave 5 - Strategic]
    G[Group gating]
    AD[Admin groups + roles]
    CMS[CMS image backend]
    Bible[Bible API]
    Native[Platform styling]
  end
  wave1 --> wave2 --> wave3 --> wave4 --> wave5
```

| Wave | Features | Rationale |
|------|----------|-----------|
| **1** | Zoom join → Application link → Cross-manual search | Highest RICE, lowest effort, no rules risk |
| **2** | Key dates + ICS → **Manual practice reminders** → Undo → Mobile nudge | Community + week-to-week formation (costly practices) |
| **3** | **Typography reset** → Questions/bookmarks → Onboarding | Craft foundation before deeper UI redesigns |
| **4** | **Gospel-sharing MVP** → Finish memorization ship → Daily redesign | Mission-shaped modules on the new type system |
| **5** | Group gating + admin → CMS → Bible API → Platform styling | Policy, backend, platform bets |

### Highest impact *right now* (override RICE if needed)

If the goal is **formation outcomes for current cohorts** rather than pure RICE:

1. **Manual practice reminders** — expensive obedience already in the manuals; just make it sticky week-to-week  
2. **Typography reset** — raises every surface before store / wider share  
3. **Gospel-sharing MVP** — testimony + “Holy Spirit, what are you saying?” prompts without waiting for a full curriculum shell  
4. Then resume Wave 1 quick wins (Zoom, application link) for growth/ops

---

## Caveats

1. **Reach uses 500 MAU baseline** — recalculate if Firebase Analytics shows different scale.
2. **RICE favours quick wins** — gospel-sharing and CMS migration score lower despite long-term strategic / missional value; use the “Highest impact right now” override when choosing formation work.
3. **Group gating and admin tooling are coupled** — plan together even when scored separately.
4. **Firestore rules** — see [FIRESTORE_RULES_REVIEW.md](./FIRESTORE_RULES_REVIEW.md) before features that write new group/user fields.
5. **Typography before redesigns** — avoid restyling Today/Manuals twice.
6. Update this doc when a feature ships or when effort estimates change after planning.

---

## Related docs

- [REVAMP_STRATEGY.md](./REVAMP_STRATEGY.md) — architecture and phased migration
- [SCHEMA_MIGRATION.md](./SCHEMA_MIGRATION.md) — Retool/Firestore field changes
- [TEST_ACCOUNTS.md](./TEST_ACCOUNTS.md) — dev accounts for QA (solo vs group)
