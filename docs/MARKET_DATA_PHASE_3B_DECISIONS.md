# Phase 3B: decisions for the owner

Status: updated 2026-12-01. B-1 and B-2 are decided by the owner (D-038 Massive as the
prioritised US source; D-039 purge design direction), recorded in [`DECISION_LOG.md`](DECISION_LOG.md).
Neither approves implementation or data retrieval. For the other items, an item moves to the
decision log only after the owner approves it in writing; until then, the default in the last
column applies. Context: [`MARKET_DATA_IMPLEMENTATION_PLAN.md`](MARKET_DATA_IMPLEMENTATION_PLAN.md)
and [`MARKET_DATA_COVERAGE_MATRIX.md`](MARKET_DATA_COVERAGE_MATRIX.md).

## Already decided (unchanged)

| Id | Decision | Source |
| --- | --- | --- |
| D-030 | 0 NOK permanently; free sources only; US and all of Europe; four rights assessed separately; no licence risk accepted on the owner's behalf | `DECISION_LOG.md` |
| D-028 | Prices accepted only after the exchange session close; calendars loaded before prices | `DECISION_LOG.md` |
| D-029 | Execution lag counted in trading sessions | `DECISION_LOG.md` |
| D-032 | Phase 3A accepted as documentation only; no source approved for production | `DECISION_LOG.md` |
| D-038 (B-1) | Massive Stocks Basic is the prioritised US price source; still Conditional until the free-plan terms are confirmed; no account, key or retrieval yet | `DECISION_LOG.md` |
| D-039 (B-2) | Design direction for a controlled, audited purge of Massive data; design only, not implemented | `DECISION_LOG.md` |

## Open decisions

### A. Permissions

| Id | Question | Options | Recommendation | Default until decided |
| --- | --- | --- | --- | --- |
| A-1 | Send the permission requests R1–R11? | Send all; send a priority set (R2 Euronext, R1 EuroCTP, R7 Massive, R8 ESMA); send none | Priority set first, sent by the owner personally | Nothing is sent. AlphaDesk never contacts providers |
| A-2 | Ask the extra backfill question (historical daily data, one-time retrieval and storage) in R2–R6, R10 and R11? | Yes; no | Yes, it is the only lawful route to European history at 0 NOK | Question included in the drafts, not sent |

### B. United States (Massive Stocks Basic)

| Id | Question | Options | Recommendation | Outcome, or default until decided |
| --- | --- | --- | --- | --- |
| B-1 (**Decided 2026-12-01, D-038**) | May the owner create a free Massive account in Phase 3B implementation? | Yes; no; wait for R7 answer | Wait for the R7 clarification first | **Decided:** Massive Stocks Basic is the prioritised US price source. Still Conditional: no account, API key or retrieval until the licence condition below is met |
| B-2 (**Decided 2026-12-01, D-039**) | How should AlphaDesk meet Massive's deletion clause (delete within 30 days if the licence ends), given that raw tables are append-only? | (a) approve a narrowly scoped, audited purge mechanism for licensed rows, added by a new migration; (b) keep Massive data outside the append-only tables (separate licensed store); (c) do not use Massive | Decide after R7; option (a) or (b) only with explicit approval | **Decided:** option (a), design direction only ([`LICENSED_DATA_PURGE_DESIGN.md`](LICENSED_DATA_PURGE_DESIGN.md)); implementation in a separate PR after owner approval |

**Condition before any Massive retrieval (not a decision; stays open until met):** automated
retrieval, permanent storage, private use and automated analysis confirmed for the free plan
(request R7), the purge mechanism implemented, tested and approved, and a separate owner approval
of the first real retrieval. Backfill and daily collection are approved separately.

### C. Scoring with short history

| Id | Question | Options | Recommendation | Default until decided |
| --- | --- | --- | --- | --- |
| C-1 | Adopt the history status (Full / Partial / Insufficient / No data) and the rule that a module without enough history returns no value and an instrument with missing modules never gets a full composite score? | Yes; no | Yes | Rule documented as a proposal; implemented only in Phase 4 with a model version |
| C-2 | How should the composite score treat missing modules? | "Not scored" until all modules exist; labelled partial score on available modules | Decide in Phase 4 with backtest evidence | No partial composite score is stored |

### D. Order of work

| Id | Question | Options | Recommendation | Default until decided |
| --- | --- | --- | --- | --- |
| D-1 | May Stage 1 (approved non-price sources: calendars, Norges Bank FX, SEC EDGAR, filings.xbrl.org) start before the price question is resolved? | Yes; no | Yes, these are approved and needed by every later stage | No implementation |
| D-2 | Approve Stage 2 (additive migrations: raw payloads, availability precision, data-quality kinds, history status)? | Yes; no; later | After D-1, as a separate PR | No migration |
| D-3 | Research the remaining European venues (BME, Wiener Börse, GPW and others) as documentation? | Yes; no | Yes, documentation only | Not researched |

## What does not need a decision

- No paid source is proposed, and none will be.
- No market is removed.
- No access control, robots rule or rate limit is bypassed.
