# Feasibility: a daily universe from free, permitted data (Phase 3A)

Status: **analysis only**, 2026-12-01. No account created, no data downloaded, no automated request
sent. Builds on [`DATA_PROVIDER_EVALUATION.md`](DATA_PROVIDER_EVALUATION.md) and does not repeat
it. Not legal advice.

**Question:** can AlphaDesk run a working daily universe (prices, volume, corporate actions,
fundamentals, FX, calendars) for the US and all of Europe using only free sources, without
breaking any source's terms?

**Short answer:** not completely, and not today.

- **US: likely feasible**, subject to a few checks, using Massive Stocks Basic for prices and SEC
  EDGAR for fundamentals. Two years of price history at most, and storage lasts only as long as
  the free account.
- **Germany: plausible going forward only**, using Deutsche Börse's free delayed data (a MiFIR
  obligation). There is no history, and the licence text still has to be read.
- **Euronext markets (Oslo, Paris, Amsterdam, Milan and others): blocked** until Euronext names a
  permitted automated access channel. Its delayed-data terms are permissive, but its website
  prohibits robots.
- **Nasdaq Nordic (Stockholm, Copenhagen, Helsinki): not free for automated use.** Delayed data
  is free to view, but machine (non-display) use is fee-liable.
- **UK, Switzerland, Spain: unknown**, because their terms have not been read.
- **The EU consolidated tape (EuroCTP)**, free for retail investors since 2026, could become the
  single EU source, but its access method and terms could not be read.
- **No European price history** from any free, permitted source. European price-based scores can
  only start after AlphaDesk has collected enough history itself.

All four permissions (automated retrieval, permanent storage, private-application use, derived
datasets) are required for automated use. A risk is never accepted on the owner's behalf.

## What a "working daily universe" needs

| Component | Minimum for AlphaDesk | Why |
| --- | --- | --- |
| Daily close, OHLC, volume per listing | Every session, by the next morning | Trend, momentum, volume, risk modules |
| History | 12 months minimum for 12-month momentum and 200-day trend; more for backtests | Module look-back |
| Splits and dividends | Ex-date and ratio/amount | Adjusted series |
| Universe membership and liquidity | Listed instruments, admission/delisting, turnover | Universe filter, survivorship |
| Market cap | Shares outstanding × price | Mid/large-cap filter |
| Fundamentals | Annual minimum | Fundamental Quality |
| FX, calendars | Daily NOK rates; session calendars | NOK valuation; D-028 |

## Building blocks found

### Prices

| Source | Markets | What is free | Permissions (retrieval / storage / private app / derived) | Feasibility |
| --- | --- | --- | --- | --- |
| **Massive Stocks Basic** | US | $0, "no credit card", 5 requests/min, end of day, **2 years** history, reference data (incl. delisted tickers in general), corporate actions, technical indicators; "split-adjusted (pass false for as-printed)" | ✅ / ⚠️ only while licensed, delete within 30 days after / ✅ "personal applications and analyses" / ⚠️ results without licensed data | **Conditional yes** |
| **Deutsche Börse delayed data** | Xetra, Börse Frankfurt, Tradegate | "free-of-charge access to delayed pre-trade and post-trade Market Data" (MiFIR Art. 13), 15-minute delay, per minute, file download service (gz/JSON), available "until midnight of the following business day" | ⚠️ download service exists; licence: free use "only granted if the User ... does not commercialize"; Data Usage Declaration may be required (FAQ, summary only) / ❓ / ✅ non-commercial / ❓ | **Plausible, forward only**; licence text to read |
| **Euronext delayed data** | Oslo, Paris, Amsterdam, Brussels, Lisbon, Milan, Dublin | Delayed data free under MiFIR; "these Terms do not impose any restrictions on the Use"; no further distribution | ❌ website prohibits robots (summary) / ✅ use unrestricted per delayed-data terms / ✅ / ✅ (no distribution) | **Blocked** until Euronext names a permitted automated channel |
| **Nasdaq Nordic delayed data** | Stockholm, Copenhagen, Helsinki (+ Baltics) | "use of Nasdaq Nordic & Baltic Delayed data is free" | ❌ "Non-Display is fee-liable regardless of whether" cloud, local or enterprise / ❓ / ✅ / ⚠️ single-security derived data fee-liable | **Not free for automated use** |
| **EuroCTP** (EU consolidated tape) | EU shares and ETFs, ~130 venues (secondary source) | ESMA: retail investors "will be able to benefit from the data free of charge"; authorised 27 July 2026, transition to 30 Sept 2026 | ❓ access method and licence not readable (site is JavaScript-only; not reachable from this environment) | **Unknown; most promising future EU path** |
| **EODHD Free** | not stated per plan | 20 calls/day, 1 year | ✅ / ✅ / ✅ / ✅ (personal plans) | Permitted, **far too small** |
| Yahoo, Stooq | US + Europe | Free websites | ❌ / ❓ | **Licence permission unresolved** |
| Alpha Vantage, Twelve Data, Tiingo | US (+ some EU) | Free tiers | see evaluation | Unresolved, insufficient or excluded |
| Deutsche Börse Public Data Set (AWS) | Xetra minute bars | Free, "Non-commercial" licence | ✅ / ⚠️ / ✅ / ✅ non-commercial | **Deprecated**: "will no longer maintain this dataset"; not a dependency |

### Universe, identity and liquidity (no prices needed)

| Source | Markets | Content | Terms | Use |
| --- | --- | --- | --- | --- |
| ESMA FIRDS | EU (EEA coverage not stated) | Reference data per instrument and trading venue (full weekly, delta daily) | No licence found on pages read | Listings, admissions, terminations |
| ESMA FITRS | EU | Per share: "average daily turnover", "average daily number of transactions", liquid flag, "most relevant market"; weekly full files, daily deltas; records older than 18 months removed from full files | No licence found; a documented machine route exists ("To support automated download") | **Liquidity filter without prices**; most relevant market per share |
| FCA FIRDS / FITRS | UK | Same structure; API `api.data.fca.org.uk`; rate limited | Only "Acceptable Use: rate limited" found | UK listings and liquidity |
| SEC `company_tickers.json` + EDGAR | US | Ticker → CIK; filings incl. delisted companies; shares outstanding in filings | SEC fair access (permitted) | US identity, shares outstanding |
| Nasdaq Trader symbol directory | US | `nasdaqlisted.txt`, `otherlisted.txt`: all US-listed symbols, exchange, ETF flag; anonymous FTP | Copyright/disclaimer page not read | US listing universe (after terms check) |

FITRS is the most useful new find: it gives an official, free liquidity measure per European share
without any price feed, so the universe filter can be partly built from it.

### Already covered in the evaluation (permitted)

SEC EDGAR (US fundamentals), filings.xbrl.org and FCA NSM (European annual reports), Norges Bank
(FX), official exchange holiday notices (calendars).

## Feasibility per market

Ratings: **Feasible** (permitted sources cover it), **Conditional** (permitted in principle;
named checks outstanding), **Forward only** (no history; AlphaDesk collects from day one),
**Blocked** (no permitted automated source found; needs written permission), **Unknown** (terms
not read).

| Market | Daily prices | Price history at start | Corporate actions | Universe & liquidity | Fundamentals | Overall |
| --- | --- | --- | --- | --- | --- | --- |
| **US** | Conditional (Massive Basic) | 2 years | Conditional (Massive Basic) | SEC + Nasdaq Trader (terms check) + Massive reference data | Feasible (EDGAR, PIT) | **Conditional: closest to working** |
| **UK** (LSE) | Unknown (UK MiFIR delayed data; LSE terms not read) | None | Manual (RNS/NSM) | FCA FIRDS/FITRS | Partial (UKSEF annual) | **Unknown → likely blocked** |
| **Norway** (Oslo Børs, Euronext) | Blocked (Euronext channel) | None | Manual (Newsweb/Euronext news) | ESMA FIRDS/FITRS if Norway included (unverified) | Partial (ESEF annual) | **Blocked** |
| **Sweden, Denmark, Finland** (Nasdaq Nordic) | Not free for automated use | None | Manual (OAMs) | ESMA FIRDS/FITRS | Partial (ESEF annual) | **Blocked** |
| **Germany** (Xetra) | Forward only (Deutsche Börse delayed data), licence check | None | Manual | ESMA FIRDS/FITRS | Weak (Germany missing from filings.xbrl.org) | **Conditional, forward only** |
| **France, Netherlands, Belgium, Portugal, Italy, Ireland** (Euronext) | Blocked (Euronext channel) | None | Manual | ESMA FIRDS/FITRS | Partial (ESEF annual; Ireland missing) | **Blocked** |
| **Spain** (BME) | Unknown | None | Manual | ESMA FIRDS/FITRS | Partial (ESEF) | **Unknown** |
| **Switzerland** (SIX) | Unknown (not EU; MiFIR does not apply) | None | Manual | Not in FIRDS (assessment) | None structured | **Unknown → likely blocked** |
| **EU via EuroCTP** | Unknown, possibly all EU venues in one feed | Unknown | — | — | — | **Unknown; check first** |

## Consequences

1. **Today, a permitted daily universe exists at most for the US.** Coverage there is conditional
   on four checks: the Massive terms page, delisted tickers on the free plan, unadjusted bars, and
   what happens to stored data if the free plan ends.
2. **Europe has no permitted price feed today.** The realistic paths are, in order of expected
   value:
   - EuroCTP: one free feed for all EU venues if its retail terms allow private automated use and
     storage.
   - Deutsche Börse delayed data for Germany.
   - Written permission from Euronext, which would cover Oslo and six other countries in one
     request.
   - A Nasdaq Nordic exemption for private non-display use.
   - LSE and SIX terms.
3. **European history is not available for free.** If a forward-only feed is permitted:
   - Trend and momentum scores (12-month look-back) can start about 12 months after collection
     begins.
   - Volume and risk scores (shorter windows) can start after about 3–6 months.
   - European backtests cover only AlphaDesk's own collection period.
4. **Fundamentals and FX are not the bottleneck.** US fundamentals are point in time; European
   annual data is partial; FX is clean.
5. **The universe filter can be partly built without prices.** FITRS turnover and the liquid flag
   come from official registers. Market cap still needs a price and shares outstanding.
6. **Manual downloads by the owner do not scale.** A daily manual download for a European
   mid/large-cap universe (estimated well over 1,000 listings) is not realistic. Manual samples
   remain useful for verification only.

## Recommended next steps (all 0 NOK, none implemented here)

| # | Step | Who | Unblocks |
| --- | --- | --- | --- |
| 1 | Read EuroCTP's retail access terms in a browser (the site did not render for automated reading) | Owner or a browser-capable session | Possibly all EU markets |
| 2 | Read the Massive terms page and confirm the free-plan scope (delisted, unadjusted bars, storage after the plan ends) | Analysis | US |
| 3 | Read Deutsche Börse's delayed-data licence and Data Usage Declaration | Analysis | Germany |
| 4 | Written requests (drafts can be prepared for the owner to send): Euronext (permitted automated access to MiFIR delayed data, private non-commercial, storage); Nasdaq Nordic (non-display exemption for one private non-professional user); LSE; SIX; Yahoo; Stooq | Owner sends | Norway, Nordics, Euronext markets, UK, Switzerland |
| 5 | Read ESMA and FCA register terms; confirm Norway's presence in FIRDS/FITRS; read the Nasdaq Trader disclaimer | Analysis | Universe and liquidity filter |
| 6 | If only the US becomes permitted: decide whether AlphaDesk runs US-only for prices while Europe shows "No data" (dropping a market needs the owner's approval; showing it as uncovered does not drop it) | Owner | Phase 3B scope |

## Sources (read 2026-12-01)

- Massive stocks page (free plan table, FAQ): https://massive.com/stocks
- Massive pricing: https://massive.com/pricing
- Deutsche Börse delayed data: https://mds.deutsche-boerse.com/mds-en/real-time-data/Delayed-data
- Deutsche Börse Market Data Policy Guidelines and FAQ v3.0: https://www.mds.deutsche-boerse.com/resource/blob/5322802/8a82ea41893249520d1b5fb4878c8dad/data/Market%20Data%20Policy%20Guidelines%20and%20FAQ_V3_0.pdf
- Deutsche Börse Public Data Set (AWS): https://registry.opendata.aws/deutsche-boerse-pds/
- Nasdaq European Data Policies: https://www.nasdaq.com/docs/data/Nasdaq_European_Data_Policies_September_2026
- Euronext delayed data terms: https://www.euronext.com/sites/default/files/stld/terms_and_conditions_for_delayed_data.pdf
- Euronext terms of use: https://euronext.com/en/terms-use
- ESMA press release, EuroCTP authorised: https://www.esma.europa.eu/sites/default/files/2026-07/ESMA71-545613100-2975%5FESMA%5Fauthorises%5FEuroCTP%5Fas%5Fthe%5FConsolidated%5FTape%5FProvider%5Ffor%5Fshares%5Fand%5Fexchange-traded%5Ffunds%5F-%5FPress%5Frelease.pdf
- ESMA on consolidated tapes: https://www.esma.europa.eu/press-news/esma-news/esma-clarifies-expectations-run-launch-eus-consolidated-tapes and https://www.esma.europa.eu/node/206377
- Go-live report (secondary): https://streamlinefeed.co.ke/news/europes-equity-consolidated-tape-goes-live-after-years-of-planning
- ESMA MiFIR reporting (FIRDS, FITRS): https://www.esma.europa.eu/data-reporting/mifir-reporting
- ESMA FITRS download instructions: https://www.esma.europa.eu/sites/default/files/2023-12/ESMA65-8-5240_FIRDS_Transparency_Download_Instructions.pdf
- FCA FIRDS and FITRS specifications: https://www.fca.org.uk/publication/systems-information/fca-firds-tech-spec.pdf , https://www.fca.org.uk/publication/systems-information/fca-fitrs-tech-spec.pdf
- Nasdaq Trader symbol directory: https://nasdaqtrader.com/Trader.aspx?id=SymbolDirDefs and https://www.nasdaqtrader.com/Trader.aspx?id=Help
- Earlier sources: see [`DATA_PROVIDER_EVALUATION.md`](DATA_PROVIDER_EVALUATION.md#sources).
