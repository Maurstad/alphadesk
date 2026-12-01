# Data source test plan (Phase 3A, free sources only)

Status: **plan only.** Nothing here has been run. Running it is Phase 3B and needs the owner's
approval. Every source in this plan is free (D-030): no account that needs payment, no trial, no
API key from a paid service. No key or secret is stored in the repository.

Goal: replace the unverified cells in [`DATA_PROVIDER_EVALUATION.md`](DATA_PROVIDER_EVALUATION.md)
with measured results on the same 100 instruments, and report **per market** how much AlphaDesk
can actually cover with free data. Insufficient coverage is documented, never hidden, and no
market is dropped without the owner's approval.

## Principles

- **Licence gate first (check G0).** A source is queried automatically only if its terms allow
  automated retrieval, permanent storage, private-application use and derived datasets, or the
  source has given written permission. Today that
  means: SEC EDGAR, Norges Bank and filings.xbrl.org may run; Massive Stocks Basic and EODHD Free
  may run after the owner approves creating the free accounts; **Yahoo/yfinance and Stooq may
  not** run automatically (licence permission unresolved) until written permission is on file. AlphaDesk never circumvents rate limits,
  robots rules, CAPTCHAs or blocks. A manual check (the owner downloads a file in a browser) is
  allowed only where the source's terms allow it.
- Same universe, same date window and same checks for each source of the same data type.
- Raw responses are saved unchanged (one file per request: URL, HTTP status, `fetched_at`,
  SHA-256 of the body) in a local, git-ignored evaluation folder. Nothing is written to Supabase
  and no market data is committed to the repository.
- Results are recorded as counts and pass/fail per check, not as copied market data.
- Every timestamp is classified with an availability precision (`exact_timestamp`, `date_only`,
  `first_observed`, `reconstructed`, `unknown`; defined in the recommendation). A date is never
  turned into an invented exact time.
- Tests that detect corrections run the same requests about 7 and 30 days apart.

## Sources under test

| Data type | Source | Automated test allowed now? |
| --- | --- | --- |
| Daily prices, dividends, splits | Yahoo via yfinance | **No**: technically evaluated – licence permission unresolved; ToS forbid automated collection without permission |
| Daily prices, US | Massive Stocks Basic (free) | After owner approval of a free account; within 5 requests/minute |
| Daily prices, control sample | EODHD Free | After owner approval of a free account; within 20 calls/day |
| Daily prices | Alpha Vantage free, Twelve Data Basic | No, until storage and derived-data permissions are confirmed |
| Daily prices | Tiingo Starter | No: persistent storage prohibited (excluded) |
| Daily prices | Euronext website and delayed-data files | No: not approved for implementation – permission unresolved (website terms prohibit robots, read as a summary only); manual sample only |
| Daily prices (control) | Stooq | **No** automated; manual browser download only if Stooq's terms allow it |
| Daily prices (control) | Official exchange web pages | Manual sample only |
| US fundamentals | SEC EDGAR | Yes (≤ 10 requests/s, identifying User-Agent) |
| European fundamentals | filings.xbrl.org | Yes (terms: no restrictions); low request rate |
| UK fundamentals and announcement times | FCA NSM | Manual search/CSV export (no API); automation only after reading the Acceptable Use Policy |
| European announcement times | National OAMs, exchange news, company IR | Manual sample until each site's terms are read |
| FX | Norges Bank | Yes (NLOD 2.0, no authentication) |
| FX (cross-check) | ECB | After its reuse terms are read |
| Calendars | Official exchange holiday notices | Manual entry with source reference |

## Test universe (100 instruments)

Identifiers below are tickers on the primary exchange plus the reason each was chosen. Corporate
events listed are **what the test expects to find**; the source must confirm them, and any
mismatch is investigated against an official source (exchange notice, company filing). Delisted
names test survivorship coverage. Source symbol formats (e.g. `VOD.L` on Yahoo, `VOD.UK` on
Stooq) are mapped in the adapter, not here. The universe stays at 50 US, 20 UK, 15 Nordic and 15
other European instruments, including delisted ones.

### United States: 50 (40 active, 10 delisted)

| # | Ticker | Exchange | Status | What it tests |
| --- | --- | --- | --- | --- |
| 1 | AAPL | XNAS | active | 4:1 split 2020-08-31; dividends |
| 2 | MSFT | XNAS | active | baseline large cap, dividends |
| 3 | AMZN | XNAS | active | 20:1 split 2022 |
| 4 | GOOGL | XNAS | active | 20:1 split 2022; share class A |
| 5 | GOOG | XNAS | active | share class C (two listings, one company) |
| 6 | META | XNAS | active | ticker change FB → META 2022 |
| 7 | NVDA | XNAS | active | 4:1 split 2021 and 10:1 split 2024 |
| 8 | BRK.B | XNYS | active | dot/hyphen symbol format (BRK.B / BRK-B) |
| 9 | JPM | XNYS | active | bank, dividends |
| 10 | JNJ | XNYS | active | Kenvue separation 2023 (exchange offer) |
| 11 | XOM | XNYS | active | acquirer of PXD (#50) |
| 12 | PG | XNYS | active | long dividend history |
| 13 | KO | XNYS | active | long dividend history |
| 14 | PEP | XNAS | active | baseline |
| 15 | WMT | XNYS | active | 3:1 split 2024 |
| 16 | HD | XNYS | active | baseline |
| 17 | UNH | XNYS | active | baseline |
| 18 | V | XNYS | active | baseline |
| 19 | MA | XNYS | active | baseline |
| 20 | BAC | XNYS | active | baseline |
| 21 | CVX | XNYS | active | baseline |
| 22 | PFE | XNYS | active | Viatris spin-off 2020 |
| 23 | MRK | XNYS | active | Organon spin-off 2021 |
| 24 | ABBV | XNYS | active | baseline |
| 25 | CSCO | XNAS | active | acquirer of SPLK |
| 26 | ORCL | XNYS | active | baseline |
| 27 | INTC | XNAS | active | dividend cut 2023 |
| 28 | IBM | XNYS | active | Kyndryl spin-off 2021 |
| 29 | CAT | XNYS | active | baseline |
| 30 | DE | XNYS | active | non-calendar fiscal year (fiscal period mapping) |
| 31 | GE | XNYS | active | 1:8 reverse split 2021; GE HealthCare 2023 and GE Vernova 2024 spin-offs |
| 32 | MMM | XNYS | active | Solventum spin-off 2024 |
| 33 | T | XNYS | active | WarnerMedia spin/merger 2022 |
| 34 | VZ | XNYS | active | baseline |
| 35 | DIS | XNYS | active | dividend suspension and resumption |
| 36 | NKE | XNYS | active | May fiscal year end |
| 37 | MCD | XNYS | active | baseline |
| 38 | COST | XNAS | active | special dividends |
| 39 | TSLA | XNAS | active | 5:1 split 2020 and 3:1 split 2022 |
| 40 | AVGO | XNAS | active | 10:1 split 2024; acquirer of VMW |
| 41 | TWTR | XNYS | delisted 2022 | taken private |
| 42 | ATVI | XNAS | delisted 2023 | acquired (cash) |
| 43 | CELG | XNAS | delisted 2019 | acquired (cash + stock + CVR) |
| 44 | XLNX | XNAS | delisted 2022 | acquired (stock) |
| 45 | BBBY | XNAS | delisted 2023 | bankruptcy |
| 46 | SIVB | XNAS | delisted 2023 | bank failure |
| 47 | FRC | XNYS | delisted 2023 | bank failure |
| 48 | LEH | XNYS | delisted 2008 | bankruptcy, pre-2010 history |
| 49 | VMW | XNYS | delisted 2023 | acquired (cash + stock) |
| 50 | PXD | XNYS | delisted 2024 | acquired (stock) |

### United Kingdom: 20 (16 active, 4 delisted), London Stock Exchange

| # | Ticker | Status | What it tests |
| --- | --- | --- | --- |
| 51 | AZN | active | GBX quote unit; also US-listed ADR (must not be confused) |
| 52 | SHEL | active | unified share structure 2022 (successor of RDSA/RDSB) |
| 53 | HSBA | active | reports in USD, trades in GBX |
| 54 | ULVR | active | baseline |
| 55 | BP. | active | trailing dot in ticker; reports in USD |
| 56 | RIO | active | dual listing (London/Australia) |
| 57 | GSK | active | Haleon demerger 2022 + share consolidation |
| 58 | BATS | active | baseline |
| 59 | DGE | active | baseline |
| 60 | REL | active | baseline |
| 61 | LSEG | active | baseline |
| 62 | BARC | active | bank |
| 63 | LLOY | active | low price in pence (decimal precision) |
| 64 | VOD | active | dividend cut 2024 |
| 65 | NG. | active | trailing dot; rights issue 2024 |
| 66 | BT.A | active | dotted share class |
| 67 | RDSB | delisted 2022 | old Royal Dutch Shell B line (identity link to SHEL) |
| 68 | AVV | delisted 2023 | acquired |
| 69 | DARK | delisted 2024 | taken private |
| 70 | SMDS | delisted 2025 | acquired (stock, cross-border) |

### Nordics: 15 (13 active, 2 delisted)

| # | Ticker | Exchange | Status | What it tests |
| --- | --- | --- | --- | --- |
| 71 | EQNR | XOSL | active | NOK listing, reports in USD |
| 72 | DNB | XOSL | active | bank, NOK |
| 73 | NHY | XOSL | active | baseline |
| 74 | TEL | XOSL | active | baseline |
| 75 | MOWI | XOSL | active | baseline |
| 76 | YAR | XOSL | active | baseline |
| 77 | VOLV-B | XSTO | active | share class suffix, SEK |
| 78 | ERIC-B | XSTO | active | share class; also US ADR |
| 79 | ATCO-A | XSTO | active | share class; share split 2022 |
| 80 | NOVO-B | XCSE | active | DKK; 2:1 split 2023 |
| 81 | MAERSK-B | XCSE | active | very high nominal price |
| 82 | NOKIA | XHEL | active | EUR in a Nordic market |
| 83 | NESTE | XHEL | active | baseline |
| 84 | ADE | XOSL | delisted 2024 | Adevinta taken private |
| 85 | SWMA | XSTO | delisted 2022 | Swedish Match acquired |

### Other Europe: 15 (12 active, 3 delisted)

| # | Ticker | Exchange | Status | What it tests |
| --- | --- | --- | --- | --- |
| 86 | ASML | XAMS | active | also US-listed (two listings) |
| 87 | SAP | XETR | active | baseline, EUR |
| 88 | SIE | XETR | active | Siemens Energy spin-off 2020 |
| 89 | ALV | XETR | active | annual dividend only |
| 90 | MC | XPAR | active | baseline |
| 91 | TTE | XPAR | active | name/ticker change from FP 2021 |
| 92 | AIR | XPAR | active | dividends suspended 2020 |
| 93 | NESN | XSWX | active | CHF |
| 94 | ROG | XSWX | active | non-voting certificate share class |
| 95 | NOVN | XSWX | active | Sandoz spin-off 2023 |
| 96 | ENEL | XMIL | active | baseline |
| 97 | SAN | XMAD | active | scrip dividends |
| 98 | LIN | XETR | delisted 2023 | Linde delisted from Frankfurt, continues on NYSE (exchange move) |
| 99 | CSGN | XSWX | delisted 2023 | Credit Suisse merged into UBS |
| 100 | WDI | XETR | insolvent 2020 | Wirecard insolvency; delisting date to verify (data quality after fraud) |

Event dates above are the expected facts to verify, not data AlphaDesk stores. If a provider and an
official source disagree, the official source wins and the provider gets a failed check.


Event dates above are the expected facts to verify, not data AlphaDesk stores. If a source and an
official source disagree, the official source wins and the tested source gets a failed check.

Note on Switzerland (#93–95, #99): Switzerland is outside the EU and ESEF. No free structured
fundamentals source was found; these rows measure how Fundamental Quality behaves with missing
data.

## Test window

- Prices and corporate actions: 2005-01-01 to the test date (covers LEH 2008, the financial crisis
  and all listed splits).
- Fundamentals: US fiscal years 2010 to latest (XBRL era); Europe from the first ESEF/UKSEF year
  (financial year 2020/2021) to latest.
- FX: 2005-01-01 to the test date, all pairs needed for NOK: USD, EUR, GBP, SEK, DKK, CHF.

## Checks

Severity: **B** = blocking (the source is rejected for that data type if it fails), **M** = major
(counted in the score), **I** = informational.

### G0. Licence gate (before any automated request)

| ID | Check | Sev |
| --- | --- | --- |
| G0.1 | Terms read and quoted: automated retrieval allowed? | B |
| G0.2 | Terms read and quoted: permanent local storage allowed (and what happens when the account ends)? | B |
| G0.3 | Terms read and quoted: use in a private application allowed? | B |
| G0.4 | Terms read and quoted: derived datasets (indicators, scores, adjusted series) allowed and storable? | B |
| G0.5 | If any of G0.1–G0.4 is unclear or denied: written permission from the source before any automated test. An owner risk acceptance is not a substitute | B |
| G0.6 | No step requires payment, a trial, or a paid account | B |

### A. Coverage and identity

| ID | Check | Sev |
| --- | --- | --- |
| A1 | Each of the 100 instruments resolves to a symbol; count found per market | B (≥ 95 % active, ≥ 70 % delisted per market) |
| A2 | Delisted instruments have history up to the delisting date (last bar within 5 trading days of the official date) | B |
| A3 | Symbol maps to the right company: name, exchange and currency match the official listing; ISIN where the source gives one | B |
| A4 | Ticker changes (META, SHEL, TTE) resolve to one continuous history or are linkable | M |
| A5 | Two listings of one company (GOOGL/GOOG, AZN London/US, ASML Amsterdam/US, LIN Frankfurt/NYSE) are distinguishable | M |
| A6 | US: ticker → CIK mapping (SEC `company_tickers.json`) for all active US names; delisted names via EDGAR company search | M |

### B. Prices

| ID | Check | Sev |
| --- | --- | --- |
| B1 | Unadjusted OHLCV obtainable: either delivered raw, or split-adjusted plus a complete split list so raw can be reconstructed (flagged `reconstructed`) | B |
| B2 | OHLC consistency: low ≤ open, close ≤ high; no zero or negative prices | B (< 0.1 % violating bars) |
| B3 | Missing trading days vs the exchange calendar (F1) | M |
| B4 | Duplicate dates | B (0) |
| B5 | London prices: unit consistently GBX, no silent switch to GBP inside a series (100x jumps) | B |
| B6 | Close on 20 random (instrument, date) pairs per market matches an official exchange close (manual sample) within 0.5 % | M |
| B7 | Reconstructed raw history: reverse-applying the split list reproduces the known pre-split price levels for AAPL, NVDA, TSLA, GE, NOVO-B, ATCO-A | B |
| B8 | Volume: same order of magnitude as the official exchange volume on the B6 sample; note if primary-exchange only | M |
| B9 | Time of availability after close for 5 sample days per market (first time the bar appears vs `session_close_at`) | I |

### C. Corporate actions

| ID | Check | Sev |
| --- | --- | --- |
| C1 | Every split listed in the universe table is present with correct ratio and ex-date | B |
| C2 | Dividends: ex-date and unadjusted amount present; currency stated (GBP vs GBX for London) | B |
| C3 | Announcement (declaration) date available from any free source, per market (% of dividends) | M |
| C4 | Spin-offs (GE, MMM, PFE, MRK, IBM, GSK, NOVN, SIE) represented in a way that allows adjustment | M |
| C5 | Reverse split (GE 2021) and share consolidation (GSK 2022) handled | M |
| C6 | Disagreements with exchange notices or company reports, per market | M |

### D. Fundamentals and point in time

| ID | Check | Sev |
| --- | --- | --- |
| D1 | US: annual and quarterly facts present in EDGAR companyfacts for all 40 active and 10 delisted US names | B |
| D2 | US: acceptance time per filing (submissions), including the 17:30 ET next-day dissemination rule | B |
| D3 | Europe: ESEF/UKSEF annual report found on filings.xbrl.org or the NSM, per market (count per year) | M (coverage measured, not a pass/fail on the market) |
| D4 | Europe: for 20 sampled reports, the official announcement time (OAM, exchange news, company IR) vs the dates in the XBRL index; classify each as `exact_timestamp`, `date_only`, `reconstructed` or `unknown` | B for any PIT claim |
| D5 | Restatement test: 5 US companies with known restatements (SEC 8-K Item 4.02); does companyfacts keep the original value with its own filing? | B for US PIT claims |
| D6 | Reported currency vs trading currency (HSBA USD, EQNR USD, BP USD) stated correctly | B |
| D7 | Stability: re-fetch after ~30 days; count changed historical values without a new filing | M |
| D8 | Swiss and other non-ESEF companies: confirm no structured free source; record as missing | I |
| D9 | Shares outstanding (for market cap): US from filings with filing date; Europe from annual reports | M |

### E. FX

| ID | Check | Sev |
| --- | --- | --- |
| E1 | Norges Bank: daily rates for USD, EUR, GBP, SEK, DKK, CHF vs NOK, 2005–today; unit multiplier (per 1 or per 100) read from the response | B |
| E2 | Norges Bank: publication time observed on 10 business days (first fetch time the new rate appears) | M |
| E3 | ECB (after its terms are read): EUR reference rates; cross rates vs Norges Bank on 50 random dates (differences reported, not repaired) | I |
| E4 | GBX never appears as an FX currency; conversion GBX → GBP is ÷100 | B |
| E5 | Missing days (Norwegian holidays, Christmas Eve) produce no rate, not a carried-forward value | B |

### F. Calendars

| ID | Check | Sev |
| --- | --- | --- |
| F1 | Trading days and holidays for XNYS, XNAS, XLON, XOSL, XSTO, XCSE, XHEL, XETR, XPAR, XAMS, XSWX, XMIL, XMAD, each row with an official source reference | B |
| F2 | Session close times including early closes (e.g. US day after Thanksgiving, London Christmas Eve) | B |

### G. Operations

| ID | Check | Sev |
| --- | --- | --- |
| G1 | Error handling: HTTP status for bad symbol, rate limit behaviour (429, retry-after), block pages | M |
| G2 | Full daily refresh for the 100 instruments: requests used, duration, failures, all within the source's published limits | M |
| G3 | Breakage history: how often the access method changed in the last 12 months (yfinance release notes, source notices) | I |

## Coverage report per market

The results are reported in this form, one row per market (US, UK, Norway, Sweden, Denmark,
Finland, Germany, France, Netherlands, Switzerland, Italy, Spain), so weak markets are visible:

| Metric | How it is measured |
| --- | --- |
| Instruments found | A1: found / tested, active and delisted separately |
| Valid daily prices | Instruments passing B2, B4, B5 |
| History depth | First and last date per instrument; median years |
| Missing trading days | B3: % of calendar sessions without a bar |
| Splits and dividends | C1, C2: % of expected events found and correct |
| Delisted coverage | A2: % of delisted names with history to the delisting date |
| Fundamentals | D1/D3: % of instruments with at least one annual report per year in the window |
| PIT quality | Share of fundamental rows per precision class (`exact_timestamp`, `date_only`, `first_observed`, `reconstructed`, `unknown`) |
| FX | E1: currency of the market available from Norges Bank for every session |
| Symbol / company mapping | A3: % mapped to the right company without manual correction |

A market is labelled **usable**, **limited** (usable with data-quality flags) or **insufficient**
(not used for ranking until improved). Thresholds: usable needs ≥ 95 % valid prices for active
names, ≥ 70 % delisted coverage and calendar coverage F1 = pass; limited needs ≥ 80 % valid
prices; below that is insufficient. Fundamentals coverage is reported separately and does not by
itself make a market insufficient; it sets the Fundamental Quality flags instead. Labelling a
market insufficient does not remove it; removal needs the owner's approval.

## Scoring

Each source and data type gets: G0 result, blocking checks passed (all required) and a
major-check pass rate. Results go into a results table appended to the evaluation document, with
the date and library or API version used.

## Cost and approval

| Step | Cost | Needs approval |
| --- | --- | --- |
| SEC EDGAR, Norges Bank, filings.xbrl.org (automated, within published limits) | 0 NOK | yes (Phase 3B start) |
| ECB, FCA NSM automation, OAMs | 0 NOK | yes, after their terms are read |
| Manual samples (exchange pages, NSM search, company IR, Stooq browser download if terms allow) | 0 NOK | yes |
| Massive Stocks Basic, EODHD Free (free accounts) | 0 NOK | yes |
| Yahoo via yfinance, Stooq | 0 NOK | **not allowed** until written permission is on file |

No step in this plan costs money. Any step that would require payment, a trial or a paid account
is out of scope (D-030).

## How results will be produced (later, after approval)

An evaluation script (Python, under `apps/quant-api/evaluation/`, not imported by application
code) that respects each source's published limits, saves raw responses locally (git-ignored),
runs the checks above and writes a results summary (counts and pass/fail only). It will be written
in Phase 3B, not now ("no application code in Phase 3A").
