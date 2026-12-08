# Market data coverage matrix (Phase 3B planning)

Status: **planning only**, 2026-12-01. Nothing has been implemented, downloaded or requested. No
account, API key or provider contact exists. Built on the merged Phase 3A documents
([`FREE_MARKET_DATA_FEASIBILITY.md`](FREE_MARKET_DATA_FEASIBILITY.md),
[`DATA_PROVIDER_EVALUATION.md`](DATA_PROVIDER_EVALUATION.md),
[`DATA_PERMISSION_REQUESTS.md`](DATA_PERMISSION_REQUESTS.md)) and on D-030 (0 NOK permanently;
US and all of Europe). The implementation proposal is in
[`MARKET_DATA_IMPLEMENTATION_PLAN.md`](MARKET_DATA_IMPLEMENTATION_PLAN.md), and the owner decisions
it needs are in [`MARKET_DATA_PHASE_3B_DECISIONS.md`](MARKET_DATA_PHASE_3B_DECISIONS.md).

This matrix restates Phase 3A findings in implementation terms. It adds no new licence
conclusions. Where Phase 3A says "Unknown", this matrix says "Unknown".

## Readiness classes

| Class | Meaning | What may happen next |
| --- | --- | --- |
| **Approved** | All rights needed for the planned use are Permitted (or Conditional with conditions AlphaDesk already meets) in the source's own terms | May be implemented in a later stage, after the owner approves that stage |
| **Conditional** | Use is possible only after written permission or clarification, or after an owner decision (for example a deletion mechanism) | Nothing until the condition is met and recorded |
| **Blocked** | The documented terms forbid the use, or allow it only against payment (equivalent to forbidden at 0 NOK) | Nothing. Only a written answer that changes the terms can reopen it |
| **Insufficient information** | The governing terms were not found or not read, or the source was not researched | Research or a written question first |

Two tracks are assessed separately for every price source:

- **Backfill**: a one-time retrieval of historical daily data, stored permanently.
- **Daily collection**: one retrieval per trading day after the close.

A source can be ready for one track and not the other.

## Provider readiness

Abbreviations: P = Permitted, C = Conditional, X = Prohibited (or paid, so prohibited at 0 NOK),
U = Unknown. "Non-display" means automated analysis by machine (indicators, scores, signals).

### Price sources

| Provider | Readiness | Automated retrieval | Permanent storage | Private personal use | Automated non-display analysis | Historical data (backfill) | Daily EOD | Coverage | Technical limitations |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **Massive Stocks Basic** (prioritised US candidate, D-038) | **Conditional** (not implementation-ready; free-plan terms to be confirmed, R7) | C: API, within rate limits | C: only while licensed; delete within 30 days after | P | P (own research and analysis) | 2 years (free plan) | Yes, previous trading day | US only | 5 requests/min; split-adjusted by default; delisted coverage and as-printed bars to verify; account and owner approval needed; deletion conflicts with append-only tables: a purge mechanism is planned ([`LICENSED_DATA_PURGE_DESIGN.md`](LICENSED_DATA_PURGE_DESIGN.md), D-039) but not implemented or tested |
| **EODHD Free** | **Conditional** (permission unresolved: whether the storage and use terms apply to the free plan is not confirmed) | U for the free plan (API access exists; terms read are not plan-specific) | U for the free plan (general terms: private, non-commercial) | C (private, non-commercial) | U for the free plan | 1 year | Yes | US and many European exchanges (to verify per venue) | 20 calls/day: about 20 instruments per day; at most a control sample, never a production source; must not lead to a paid upgrade |
| **Euronext delayed-data files** (Oslo, Paris, Amsterdam, Brussels, Lisbon, Dublin, Milan, Athens) | **Conditional** (not approved for implementation – permission unresolved; request R2) | U | U | P (display); U (non-display) | U (EMDA Oct 2026: licence and fees for licensees) | None free (files kept about 24 hours; historical products are paid) | Trade-level files, same day | 8 Euronext markets | Trade-level data must be aggregated to daily OHLCV; no corporate actions; website robots rule (summary only) |
| **LSEG delayed data** | **Conditional** (request R5) | U | U | C ("Users can use") | U | None found free | Per-minute files, 15-minute delay | UK (LSE, Turquoise pre-trade) | Per-minute files must be aggregated; no EOD file listed |
| **Deutsche Börse delayed data** | **Conditional** (request R4) | U | U | U (MDDA: business entities only) | U | None (available until next business day) | Per-minute files | Germany (Xetra, Börse Frankfurt) | Per-minute aggregation; MDDA may exclude private persons |
| **Nasdaq Nordic delayed data** | **Blocked** at 0 NOK (request R3 could reopen) | X (machine access is fee-liable non-display) | U | P (view, manual CSV) | X | None (current day only) | CSV per instrument, current day | Sweden, Denmark, Finland, Baltics | One CSV per instrument; 24-hour retention |
| **EuroCTP** | **Blocked** at 0 NOK until written clarification (request R1) | X as written | U | P (display, retail) | X as written (Data Licence before any Non-Display Use); MiFIR Art. 27h question open | Paid (historical files €204 per day) | Consolidated, real-time until midnight UTC | EU venues | EOD files only under paid licence; Web API priced |
| **SIX closing-price files** | **Insufficient information** (request R6) | U | U | U | U | Unknown | Daily closing prices and turnover files | Switzerland | Free status of files not stated |
| **Yahoo Finance / yfinance** | **Blocked** without written permission (request R10) | X without permission | U | U | U | Long history (technically) | Yes (technically) | US and most of Europe | Unofficial interface; terms forbid automated collection without "express, prior permission" |
| **Stooq** | **Insufficient information** (request R11) | U (robots disallowed, CAPTCHA) | U | U | U | Long history (technically) | Yes (technically) | US and parts of Europe | Terms not readable; access controls must not be bypassed |
| **Alpha Vantage free** | **Insufficient information** | U | U | P (personal) | U | About 100 days on the free plan | Yes | Mainly US | 25 calls/day |
| **Twelve Data Basic** | **Insufficient information** | C (within limits) | U | P (personal) | C | Unverified | Yes | No Nordic markets | Free-plan storage terms not read; no corporate actions |
| **Tiingo Starter** | **Blocked** | C | X (no persistent storage) | P (internal) | C | — | Yes | US only | Excluded in Phase 3A |
| **BME (Spain)** | **Blocked** at 0 NOK as written | U | C (licensee terms) | U | X (fee-liable) | Not found free | Not found free | Spain | Details in [`EUROPEAN_VENUES_RESEARCH.md`](EUROPEAN_VENUES_RESEARCH.md) |
| **Wiener Börse (Austria)** | **Blocked** at 0 NOK as written | C (under contract) | C (under contract) | U | X (direct agreement, fee) | No (on request, priced) | No (licence fee) | Austria | Same research document |
| **GPW Warsaw (Poland)** | **Blocked** for EOD and history (paid) | U | X for ordered products without consent | U | X as written (licensed) | No (paid) | No (paid) | Poland | Same research document |
| **BVB Bucharest (Romania)** | **Blocked** without written consent | X (automated programs forbidden) | X without consent | C (strictly personal) | C | Not found | Not found | Romania | Same research document |
| **Nasdaq Iceland** | **Blocked** at 0 NOK as written (provisional) | C | C | U | X (fee-liable non-display) | Not found | Not found | Iceland | Same research document |
| **Prague, Budapest, Zagreb, Ljubljana, BSE Sofia, Luxembourg** | **Conditional** (written permission or agreement) | U or C per venue | U or C per venue | C | U or C per venue | Free to view or download on some websites (Budapest, Zagreb, Ljubljana) | Free to view on some websites | Czechia, Hungary, Croatia, Slovenia, Bulgaria, Luxembourg | Free to view is not free to use in automated analysis; Zagreb and Ljubljana derived and non-display fees listed by Wiener Börse; per-venue detail in the research document |
| **Cyprus, Malta** | **Insufficient information** | U | U | U | U | U | U | Cyprus, Malta | Terms not found |

### Non-price sources

| Provider | Readiness | Automated retrieval | Permanent storage | Private personal use | Automated non-display analysis | Historical data | Daily availability | Coverage | Technical limitations |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **SEC EDGAR** (fundamentals, filings) | **Approved** | P (≤ 10 requests/s, declared User-Agent) | P | P | P | Full filing history with filing dates | Filings as published | US fundamentals | No prices; XBRL tags vary by company |
| **Norges Bank** (FX) | **Approved** | P | P (NLOD 2.0) | P | P | Long daily history | Daily | NOK against major currencies | Business days only; no weekend rates |
| **filings.xbrl.org** (ESEF/UKSEF annual reports) | **Approved** | P | P | P | P ("no restrictions") | Since about 2021 (ESEF start) | As filed | EU/UK annual reports | Incomplete: Germany and Ireland largely missing, Switzerland outside ESEF; annual only |
| **ESMA FIRDS/FITRS** (EU universe, liquidity) | **Conditional** (request R8; interpretation favourable) | U (automated listing documented technically) | U ("reproduction ... authorised") | U | C | FITRS full files keep 18 months | Weekly full, daily delta | EU instruments, turnover, liquidity flag | Norway coverage to verify; no Switzerland or UK |
| **FCA FIRDS/FITRS** (UK universe) | **Blocked** without written consent (request R9) | X without consent | X without permission | C | X without permission | — | Daily | UK instruments | Website terms require written consent for bots and storage |
| **Exchange holiday notices** (calendars) | **Approved** for manual entry | Not needed (manual, yearly) | P (facts) | P | P | Current and next year | Yearly | Every exchange in scope | Early-close times must be entered from official notices |

## Coverage by market

"Daily prices" means daily OHLCV and volume for automated scoring. A market is covered only when
its price source is Approved for both the track and the use. Today no price source is Approved
for production, so **no market has covered daily prices today**.

| Market | Best price candidate | Backfill route at 0 NOK | Daily collection route | Universe and liquidity | Fundamentals | Coverage today | Gap |
| --- | --- | --- | --- | --- | --- | --- | --- |
| United States | Massive Stocks Basic (prioritised, D-038) | 2 years, Conditional | Conditional | SEC (Approved), Massive reference (Conditional) | SEC EDGAR (Approved) | **Not covered** (Conditional – not implementation-ready) | Free-plan terms confirmed (R7); purge mechanism implemented and tested (designed, D-039); free account and first retrieval approved by the owner; delisted coverage |
| United Kingdom | LSEG delayed data | None found | Conditional (R5) | FCA: Blocked without consent | UKSEF annual (partial) | **Not covered** | Price permission; universe source |
| Norway | Euronext | None found (R2 asks) | Conditional (R2) | ESMA FITRS (Conditional; Norway unverified) | ESEF annual (partial) | **Not covered** | Permission; history |
| Sweden, Denmark, Finland | Nasdaq Nordic | None found | Blocked (non-display fees) | ESMA FITRS (Conditional) | ESEF annual (partial) | **Not covered** | Non-display waiver |
| Germany | Deutsche Börse | None found | Conditional (R4) | ESMA FITRS (Conditional) | Weak (missing from filings.xbrl.org) | **Not covered** | Permission; private-person licensee question |
| France, Netherlands, Belgium, Portugal, Ireland, Italy, Greece | Euronext | None found (R2 asks) | Conditional (R2) | ESMA FITRS (Conditional) | ESEF annual (partial; Ireland missing) | **Not covered** | Permission; history |
| Switzerland | SIX closing-price files | Unknown (R6) | Insufficient information | Not in FIRDS | None structured | **Not covered** | Permission; universe source |
| Spain, Austria, Poland, Romania, Iceland | None (Blocked at 0 NOK as written, see research) | None found | Blocked at 0 NOK as written | ESMA FITRS (Conditional; Iceland to verify) | ESEF annual (partial) | **Not covered** | Written answer that changes the terms |
| Czechia, Hungary, Croatia, Slovenia, Bulgaria, Luxembourg | Venue website data (Conditional) | Website history to view or download (Budapest, Zagreb, Ljubljana); use unresolved | Conditional (written permission) | ESMA FITRS (Conditional) | ESEF annual (partial) | **Not covered** | Written permission; no request drafted yet |
| Cyprus, Malta | Not found | Unknown | Unknown | ESMA FITRS (Conditional) | ESEF annual (partial) | **Not covered** | Terms not found |
| EU-wide | EuroCTP | Paid | Blocked at 0 NOK as written | — | — | **Not covered** | Written clarification (R1) |

The universe stays the US and all of Europe (D-030). Uncovered markets are shown in the product as
"No data" with their coverage status, never hidden or removed.

## Data-quality risks per source type

| Risk | Where it applies | Consequence | Handling (planned) |
| --- | --- | --- | --- |
| Trade-level or per-minute data must be aggregated to daily bars | Euronext, LSEG, Deutsche Börse | Open/high/low/close and volume are AlphaDesk's own derivation, not an official close | Store as derived, flag `aggregated_from_trades`; compare with official closing prices where permitted |
| Auction close vs last trade | All exchange files | Closing price may differ from the official close | Prefer closing-auction prints where identifiable; flag otherwise |
| No free corporate actions in Europe | All European venues | Splits and dividends must come from issuer and exchange notices | Manual entry with `available_at`; adjusted series only when actions are complete |
| Split-adjusted default | Massive | Raw price could be confused with adjusted | Request as-printed bars; store raw only; derive adjusted series from `corporate_actions` |
| Survivorship bias | All sources without delisted history | Backtests overstate returns | Universe snapshots from day 1; label earlier backtests as survivorship-biased |
| Short history | All markets without lawful backfill | Long-lookback modules cannot be computed | Explicit history status per instrument (see the implementation plan); no full score with missing modules |
| Missing days | All sources | Gaps distort indicators | `data_quality_events` (`missing_date`, `gap`), never filled |
| Different identifiers per source | All | Wrong instrument mapping | `instrument_identifiers` with validity periods; `identity_conflict` events |
| Coverage of mid-caps in free data | EODHD Free, Massive | Some instruments missing | Per-market coverage report: usable / limited / insufficient |
