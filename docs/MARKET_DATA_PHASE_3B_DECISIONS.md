# Phase 3B: decisions for the owner

Status: updated 2026-12-01 after the owner's written approval of A-1, A-2, C-1, D-1 and D-3
(recorded as D-033 to D-037 in [`DECISION_LOG.md`](DECISION_LOG.md)). B-1, B-2, C-2 and D-2 remain
open; for those, the default in the last column applies. Context: [`MARKET_DATA_IMPLEMENTATION_PLAN.md`](MARKET_DATA_IMPLEMENTATION_PLAN.md)
and [`MARKET_DATA_COVERAGE_MATRIX.md`](MARKET_DATA_COVERAGE_MATRIX.md).

## Already decided (unchanged)

| Id | Decision | Source |
| --- | --- | --- |
| D-030 | 0 NOK permanently; free sources only; US and all of Europe; four rights assessed separately; no licence risk accepted on the owner's behalf | `DECISION_LOG.md` |
| D-028 | Prices accepted only after the exchange session close; calendars loaded before prices | `DECISION_LOG.md` |
| D-029 | Execution lag counted in trading sessions | `DECISION_LOG.md` |
| D-032 | Phase 3A accepted as documentation only; no source approved for production | `DECISION_LOG.md` |
| D-033 (A-1) | Priority requests R2 Euronext, R1 EuroCTP, R7 Massive and R8 ESMA; sent personally by the owner; nothing sent automatically | `DECISION_LOG.md` |
| D-034 (A-2) | The free historical EOD backfill question is included in R2–R6, R10 and R11 | `DECISION_LOG.md` |
| D-035 (C-1) | History status Full / Partial / Insufficient / No data; missing history is never replaced by artificial values | `DECISION_LOG.md` |
| D-036 (D-1) | Stage 1 may start with the approved non-price sources (SEC EDGAR, Norges Bank FX, filings.xbrl.org, official exchange calendars) | `DECISION_LOG.md` |
| D-037 (D-3) | Documentation-based research of the remaining European venues | `DECISION_LOG.md` |

## Decisions

Status column: **Approved 2026-12-01** or **Open**.

### A. Permissions

| Id | Question | Options | Recommendation | Outcome, or default until decided |
| --- | --- | --- | --- | --- |
| A-1 (**Approved 2026-12-01**) | Send the permission requests R1–R11? | Send all; send a priority set (R2 Euronext, R1 EuroCTP, R7 Massive, R8 ESMA); send none | Priority set first, sent by the owner personally | **Approved:** priority R2, R1, R7, R8; sent only by the owner; AlphaDesk never contacts providers |
| A-2 (**Approved 2026-12-01**) | Ask the extra backfill question (historical daily data, one-time retrieval and storage) in R2–R6, R10 and R11? | Yes; no | Yes, it is the only lawful route to European history at 0 NOK | **Approved:** question included in the drafts (not sent) |

### B. United States (Massive Stocks Basic)

| Id | Question | Options | Recommendation | Outcome, or default until decided |
| --- | --- | --- | --- | --- |
| B-1 (Open) | May the owner create a free Massive account in Phase 3B implementation? | Yes; no; wait for R7 answer | Wait for the R7 clarification first (owner, 2026-12-01) | No account |
| B-2 (Open) | How should AlphaDesk meet Massive's deletion clause (delete within 30 days if the licence ends), given that raw tables are append-only? | (a) approve a narrowly scoped, audited purge mechanism for licensed rows, added by a new migration; (b) keep Massive data outside the append-only tables (separate licensed store); (c) do not use Massive | Decide after R7; option (a) or (b) only with explicit approval | No deletion or retention change; no Massive data stored |

### C. Scoring with short history

| Id | Question | Options | Recommendation | Outcome, or default until decided |
| --- | --- | --- | --- | --- |
| C-1 (**Approved 2026-12-01**) | Adopt the history status (Full / Partial / Insufficient / No data) and the rule that a module without enough history returns no value and an instrument with missing modules never gets a full composite score? | Yes; no | Yes | **Approved:** rule adopted; implemented in Phase 4 with a model version; never filled with artificial values |
| C-2 (Open) | How should the composite score treat missing modules? | "Not scored" until all modules exist; labelled partial score on available modules | Decided in Phase 4 with backtest evidence (owner, 2026-12-01) | No partial composite score is stored |

### D. Order of work

| Id | Question | Options | Recommendation | Outcome, or default until decided |
| --- | --- | --- | --- | --- |
| D-1 (**Approved 2026-12-01**) | May Stage 1 (approved non-price sources: calendars, Norges Bank FX, SEC EDGAR, filings.xbrl.org) start before the price question is resolved? | Yes; no | Yes, these are approved and needed by every later stage | **Approved:** Stage 1 plan in [`STAGE_1_IMPLEMENTATION_PLAN.md`](STAGE_1_IMPLEMENTATION_PLAN.md); code only in a later PR after the owner approves the plan; no real data fetched without separate approval |
| D-2 (Open) | Approve Stage 2 (additive migrations: raw payloads, availability precision, data-quality kinds, history status)? | Yes; no; later | After Stage 1, as a separate PR (owner, 2026-12-01) | No migration |
| D-3 (**Approved 2026-12-01**) | Research the remaining European venues (BME, Wiener Börse, GPW and others) as documentation? | Yes; no | Yes, documentation only | **Approved:** results in [`EUROPEAN_VENUES_RESEARCH.md`](EUROPEAN_VENUES_RESEARCH.md) |

## What does not need a decision

- No paid source is proposed, and none will be.
- No market is removed.
- No access control, robots rule or rate limit is bypassed.
