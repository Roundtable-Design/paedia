# Cohort variables

Everything that changes between cohorts, and the **manual checklist for starting a new programme**.

Per [D10](decisions.md) and [D18](decisions.md): admin tooling stays as Retool for now; the app calendar may be sparse; only the men's cohort is live.

---

## Live cohort (Men 2026)

| Field | Value |
|-------|-------|
| Status | Live — WhatsApp-led culture; app calendar may stay empty |
| Progress (as of 12 Aug 2026) | ~day 65–66 |
| **Day 90** | **6 September 2026** |
| **Exit statement night** | **26 September 2026** |
| Other meetings / hike / check-ins | Not required in the app for this cohort; handled on WhatsApp |

Derived day 1 from day 90 = 6 Sept − 89 days ≈ **9 June 2026** (confirm with leadership if needed; the manual still says May 1 and is out of date).

---

## Checklist — starting a new programme

Do this by hand when a cohort begins. There are only a couple of cohorts a year.

### Identity

- [ ] Cohort name (e.g. `Women 2027`)
- [ ] Gender (`male` / `female`) — drives which manual variant is shown
- [ ] Leader (must be a participant)

### Calendar (minimum)

- [ ] **Day 1 date** (everything else can be derived or added later)
- [ ] **Day 90 date** (or derive as day 1 + 89)
- [ ] Pre-start business meeting / Q&A (optional in app)
- [ ] Opening statement dinner / share night
- [ ] Weekly meeting weekday + time + online/in-person pattern
- [ ] Hike or camping day (if any)
- [ ] Worship night (if any)
- [ ] **Exit statement night**
- [ ] 6-week check-in
- [ ] 6-month check-in

It is fine to leave the calendar sparse and add events as they are confirmed. The men's 2026 cohort demonstrates that.

### Group rhythm

- [ ] Sabbath **relaxation rota order** (who chooses which week) — needed for [D3](decisions.md)
- [ ] Do **not** require Lord's Day hours in the app ([D17](decisions.md)) — flexible per person

### People

- [ ] Member roster (Firestore `groups.usersIDs`)
- [ ] Mainstay pairings (`groups.mainstays`)
- [ ] Facilitator role (`groups.roles`) — no read access to private data ([D6](decisions.md))

### Links

- [ ] Confirm survey link still current: `https://forms.gle/NNx1aDePcgY1F3H99`
- [ ] Application Google Form / Josh email ([D15](decisions.md))

### Manual / CMS

- [ ] Update the correct gender variant of **"The dates"** in Retool if leadership still uses it as the human-readable record
- [ ] Prefer not to hand-write day numbers next to dates — they drift; derive from day 1

---

## Static — do not change per cohort

- Giving What We Can quiz, Christians for Impact, day 91 resource links
- Intercession theme suggestions (Mon–Sun)
- Weekly meeting liturgy and Lord's Supper liturgy
- The disciplines, three food options, examen movements
- Discernment questions ([paedia-discernment-questions.pdf](paedia-discernment-questions.pdf))

---

## Future structured model (when Retool is dropped)

```
cohorts/{cohortId}
  name, gender, leaderUid
  startDate                       // day 1; day N and day 90 derived
  meetingWeekday, meetingTime, meetingDurationMinutes
  events: [{ type, date, label, mode }]
  relaxationRota: [uid]
  surveyUrl, applicationUrl

cohorts/{cohortId}/weeks/{weekNumber}
  relaxedDiscipline
  chosenByUid
  note
```

Lord's Day hours are intentionally **not** in this model ([D17](decisions.md)).
