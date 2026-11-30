# Data provider test plan (Phase 3A)

Status: **plan only.** Nothing here has been run. Running it needs the owner's approval because it
requires provider accounts (see [Cost and approval](#cost-and-approval)). No API keys are stored in
the repository; test runs read keys from server-side environment variables only.

Goal: replace the unverified cells in [`DATA_PROVIDER_EVALUATION.md`](DATA_PROVIDER_EVALUATION.md)
with measured results, on the same 100 instruments for every provider, before a provider is chosen.

## Principles

- Same universe, same date window, same checks for each provider.
- Raw responses are saved unchanged (file per request, with URL without the key, HTTP status,
  `fetched_at`, SHA-256 of the body) in a local, git-ignored evaluation folder. Nothing is written
  to Supabase and nothing is committed to the repository (licences forbid redistribution).
- Results are recorded as counts and pass/fail per check, not as copied market data.
- A provider is not chosen on documentation alone: every **blocking** check below must pass.
- Tests that run twice (correction detection) use the same requests about 7 and 30 days apart.

## Test universe (100 instruments)

Identifiers below are tickers on the primary exchange plus the reason each was chosen. Corporate
events listed are **what the test expects to find**; the provider must confirm them, and any
mismatch is investigated against an official source (exchange notice, company filing). Delisted
names test survivorship coverage. Provider symbol formats (e.g. `VOD.LSE` vs `VOD.L`) are mapped
in the adapter, not here.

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

## Test window

- Prices and corporate actions: 2005-01-01 to the test date (covers LEH 2008, the financial crisis
  and all listed splits).
- Fundamentals: fiscal years 2015 to latest.
- FX: 2005-01-01 to the test date, all pairs needed for NOK: USD, EUR, GBP, SEK, DKK, CHF.

## Checks

Severity: **B** = blocking (provider is rejected for that data type if it fails), **M** = major
(counted in the score), **I** = informational.

### A. Coverage and identity

| ID | Check | Sev |
| --- | --- | --- |
| A1 | Each of the 100 instruments resolves to a symbol; count found / 100 per region | B (≥ 95 % active, ≥ 70 % delisted per region) |
| A2 | Delisted instruments have history up to the delisting date (last bar within 5 trading days of the official date) | B |
| A3 | ISIN returned and correct for active instruments | M |
| A4 | Ticker changes (META, SHEL, TTE) resolve to one continuous history or are linkable | M |
| A5 | Two listings of one company (GOOGL/GOOG, AZN London/US, ASML Amsterdam/US, LIN Frankfurt/NYSE) are distinguishable | M |

### B. Prices

| ID | Check | Sev |
| --- | --- | --- |
| B1 | Raw OHLCV available (not split- or dividend-adjusted) | B |
| B2 | OHLC consistency: low ≤ open, close ≤ high; no zero/negative prices | B (< 0.1 % violating bars) |
| B3 | Missing trading days vs the exchange calendar (Norges Bank/exchange holiday lists for sample years) | M |
| B4 | Duplicate dates | B (0) |
| B5 | London prices: unit explicitly GBX (or documented), no silent switches to GBP inside a series | B |
| B6 | Raw close on 20 random (instrument, date) pairs matches an official exchange close within 0.5 % | M |
| B7 | Provider-adjusted close reproduced from raw prices + provider corporate actions within 0.1 % | M |
| B8 | Publication delay after close for 5 sample days per region (fetched minutes after `session_close_at`) | I |

### C. Corporate actions

| ID | Check | Sev |
| --- | --- | --- |
| C1 | Every split listed in the universe table is present with correct ratio and ex-date | B |
| C2 | Dividends: ex-date and unadjusted amount present; currency stated (GBP vs GBX for London) | B |
| C3 | Declaration date present (% of dividends, per region) — needed for `corporate_actions.available_at` | M |
| C4 | Spin-offs (GE, MMM, PFE, MRK, IBM, GSK, NOVN, SIE) represented in a way that allows adjustment | M |
| C5 | Reverse split (GE 2021) and share consolidation (GSK 2022) handled | M |

### D. Fundamentals and point in time

| ID | Check | Sev |
| --- | --- | --- |
| D1 | Annual and quarterly (or semi-annual for Europe) statements present 2015–latest | B |
| D2 | A publication timestamp exists per period (filing/acceptance date) | B |
| D3 | US: provider's filing date equals SEC EDGAR filing date (all 40 active US names, last 8 quarters) | B for US PIT use |
| D4 | Europe: filing date vs the company's actual report publication date (press release) for 20 sampled reports | M; if mostly equal to period end → reject as PIT source |
| D5 | Restatement test: 5 companies with known restatements (selected from SEC 8-K Item 4.02 filings); does the provider keep the original value? | B for PIT claims |
| D6 | Reported currency vs trading currency (HSBA USD, EQNR USD, BP USD) stated correctly | B |
| D7 | Stability: re-fetch after ~30 days; count changed historical values with no new filing | M |

### E. FX

| ID | Check | Sev |
| --- | --- | --- |
| E1 | Norges Bank: daily rates for USD, EUR, GBP, SEK, DKK, CHF vs NOK, 2005–today; API format and terms | B |
| E2 | ECB: EUR reference rates for the same currencies | M |
| E3 | Provider FX vs Norges Bank on 50 random dates: difference distribution (expected small, different fixing times) | I |
| E4 | GBX never appears as an FX currency; conversion GBX → GBP is ÷100 | B |

### F. Calendars

| ID | Check | Sev |
| --- | --- | --- |
| F1 | Trading days and holidays for XNYS, XNAS, XLON, XOSL, XSTO, XCSE, XHEL, XETR, XPAR, XAMS, XSWX, XMIL, XMAD | B |
| F2 | Session close times including early closes (e.g. US day after Thanksgiving, London Christmas Eve) | B |

### G. Operations and licence

| ID | Check | Sev |
| --- | --- | --- |
| G1 | Error handling: HTTP status for bad symbol, rate limit (429) behaviour, retry-after | M |
| G2 | Full daily refresh for 100 instruments: calls used, duration, failures | M |
| G3 | Written confirmation from the provider that private local storage of all fetched data is allowed for one non-professional user | B |
| G4 | Cost for the full US + Europe universe (≈ 2,000–3,000 instruments) within the plan's limits | M |

## Scoring

Each provider and data type (prices, corporate actions, fundamentals, FX, calendars) gets: blocking
checks passed (all required) and a major-check pass rate. Results go into a results table appended
to the evaluation document, with the date and plan used. A data type may come from different
sources (e.g. FX from Norges Bank, US fundamentals from SEC EDGAR).

## Cost and approval

| Step | Cost | Needs approval |
| --- | --- | --- |
| Free sources (SEC EDGAR, Norges Bank, ECB) | free | yes (network access only, no account) |
| EODHD free/`demo` key | free, 20 calls/day: enough for a smoke test only | yes |
| EODHD one month All-in-One | $99.99, non-refundable | **yes** |
| FMP one month Ultimate (only if G3 is resolved first) | $139 | **yes** |

Proposed order: free sources and EODHD free key first; then one paid month of the leading
candidate; the second provider only if the first fails a blocking check.

## How results will be produced (later, after approval)

An evaluation script (Python, under `apps/quant-api/evaluation/`, not imported by application code)
that reads keys from environment variables, saves raw responses locally (git-ignored), runs the
checks above and writes a results summary (counts and pass/fail only). It will be written in Phase
3B, not now, per the rule "no application code in Phase 3A".
