# Data provider evaluation (Phase 3A)

Status: **research only.** No account was created, no API key used, no paid service contacted and
no data downloaded. Every statement below comes from the provider's public pages on
**2026-11-30** (links in each section and in [Sources](#sources)). Where a page did not answer a
question, the cell says **unverified** and the question is in
[Unresolved questions](#unresolved-questions) or the test plan. Nothing here is assumed from
memory or marketing summaries. Prices are personal-plan list prices in USD and change often.

Companion documents: [`DATA_PROVIDER_TEST_PLAN.md`](DATA_PROVIDER_TEST_PLAN.md),
[`DATA_PROVIDER_RECOMMENDATION.md`](DATA_PROVIDER_RECOMMENDATION.md).

## What AlphaDesk needs from a provider

Derived from the product spec and the Phase 2 schema (`docs/DATA_MODEL.md`):

| Need | Why | Phase 2 table |
| --- | --- | --- |
| Raw (unadjusted) daily OHLCV, US + UK + Nordics + rest of Europe | Prices stored raw; adjusted series derived by AlphaDesk | `daily_prices` |
| Splits and dividends with ex-date, unadjusted amounts and ideally declaration date | Point-in-time adjusted series need `available_at` of each action | `corporate_actions` |
| Delisted securities with history, US **and** Europe | Survivorship-bias-free universe | `instruments.delisted_on`, `universe_snapshots` |
| Ticker changes / identifiers (ISIN) | Ticker is not the identity | `instrument_listings`, `instrument_identifiers` |
| Fundamentals with **when they became public**, and the original value if later restated | Point in time, no look-ahead | `fundamentals.published_at`, restatement rows |
| Analyst estimate snapshots with publication time | Optional; only if a model needs them | `fundamental_estimates.available_at` |
| Daily FX for USD, EUR, GBP, SEK, DKK, CHF vs NOK (and USD for thresholds) with observation time | NOK valuation, USD universe thresholds | `fx_rates` |
| Exchange calendars with session close times | Prices are rejected without them (D-028) | `exchange_trading_days` |
| GBX vs GBP stated explicitly | Quote unit (D-023) | `instrument_listings.quote_unit` |
| Licence that allows storing data locally for one private investor | All raw data is stored append-only | — |

## Providers evaluated

| Provider | Why included |
| --- | --- |
| **Financial Modeling Prep (FMP)** | Required by the brief |
| **EOD Historical Data (EODHD)** | Required by the brief |
| **SEC EDGAR** (free, official) | The only source checked that gives exact filing/acceptance timing for US fundamentals |
| **Norges Bank** and **ECB** reference rates (free, official) | Official NOK and EUR fixings with a published fixing time |
| Sharadar (via Nasdaq Data Link / QuantRocket) | Known survivorship-bias-free US dataset; checked as a US benchmark |
| Norgate Data | Survivorship-bias-free prices; checked for coverage |
| Tiingo | Offers an explicit "point-in-time (as-reported)" fundamentals view |
| SimFin | Low-cost fundamentals with as-reported variants |
| LSEG (Refinitiv) Point-in-Time Fundamentals | Institutional reference for true PIT including non-US |

## Comparison matrix

Legend: ✅ documented on the provider's own page · ⚠️ partly / with a documented limitation ·
❌ documented as not available · ❓ not documented (must be tested).

| # | Criterion | FMP | EODHD | SEC EDGAR | Sharadar | Norgate | Tiingo | LSEG PIT |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | US + European exchange coverage | ⚠️ Premium: US, UK, Canada only. EU/Nordics only on Ultimate ("Full", markets not listed) | ✅ ~70 exchanges incl. LSE, XETRA, Paris; all on every paid plan | US filers only | ❌ US only | ❌ US, ASX, TSX only | ❌ US only (fundamentals) | ✅ US + non-US (list not public) |
| 2 | Historical daily OHLCV | ✅ 30+ years on Premium/Ultimate | ✅ 30+ years | — | ✅ US since 1998 | ✅ US since 1950/1990 by tier | ❓ (separate product) | — |
| 3 | Raw vs adjusted prices | ✅ separate endpoints: non-split-adjusted, split-adjusted (`/full`), dividend-adjusted | ✅ OHLC raw; `adjusted_close` split+dividend (CRSP method); volume split-adjusted | — | ❓ | ❓ | ❓ | — |
| 4 | Splits and dividends | ✅ per-symbol splits (numerator/denominator) and dividends with declaration, record, payment dates | ✅ splits (ex-date, ratio) and dividends with declaration/record/payment dates and unadjusted value; optional fields thin outside US/Canada | — | ❓ | ❓ | ❓ | — |
| 5 | Delisted securities | ⚠️ delisted endpoint **US only**; Premium and above | ✅ per exchange (`delisted=1`); EOD for all, fundamentals/dividends/splits only for delistings **after 2018**; "may contain gaps" | — | ✅ US | ✅ US/ASX/TSX (Platinum+) | ❓ | ❓ |
| 6 | Historical fundamentals | ✅ 30+ years (Premium: US/UK/CA; Ultimate: full) | ✅ US from 1985, non-US from 2000; minor companies only 6 years / 20 quarters | ✅ XBRL since ~2009 | ✅ US since 1990 | ❌ current only | ✅ US 20+ years | ✅ US from 1989, non-US from 1997 |
| 7 | Point-in-time fundamentals / publication timestamps | ⚠️ `filingDate` and `acceptedDate` fields; FAQ: **international filing dates are mapped to the report date** (not a real publication time) | ⚠️ `filing_date` per period; **corrections overwrite, no vintages** (methodology page) | ✅ filing date and accession per fact; bulk + API | ❓ (datekey fields not on pages read) | ❌ | ✅ "Point-in-Time (As-Reported)" view using filing date | ✅ "original data is never overwritten" |
| 8 | Statements and restatements | ⚠️ as-reported endpoints exist (FAQ: US only); no version history documented | ❌ only current version kept | ✅ each filing keeps its own values (restated values appear in later filings) — to confirm in tests | ❓ | ❌ | ✅ as-reported vs latest-reported views | ✅ original + restated |
| 9 | Analyst estimates | ⚠️ endpoint exists; historical snapshots ❓ | ⚠️ `Earnings.Trend` (current consensus); no vintages | ❌ | ❌ | ❌ | ❌ | (separate product) |
| 10 | FX incl. GBP/GBX | ⚠️ forex EOD on Starter+; historical depth ❓; GBX only mentioned for peer market caps | ✅ pairs as `EURUSD.FOREX`; **London prices in pence, fundamentals currency GBX, dividends in GBP** (documented) | — | — | ⚠️ selected forex | — | — |
| 11 | Reliability and limits | 300/750/3000 calls per minute; bandwidth 20/50/150 GB per 30 days; bulk only on Ultimate; SLA only Enterprise | 100,000 calls/day, 1,000/min; fundamentals request = 10 calls; no SLA on personal plans | 10 requests/second, User-Agent required, no key | ❓ | Windows desktop app | ❓ | ❓ |
| 12 | Price (personal, per month) | Starter $29, Premium $69, **Ultimate $139** (annual ≈ $19/$49/$99) | EOD $19.99, Fundamentals $59.99, **All-in-One $99.99** (annual $999.90) | Free | not published on pages read | US Platinum USD 630/yr | Power $30 + history add-on | not published |
| 13 | Licence for AlphaDesk's use (one private investor, stored locally) | ⚠️ personal non-commercial use allowed, but the data-use policy (as summarised) **prohibits storing or caching data to accumulate it** → must be clarified | ✅ personal users may "store, manipulate, and analyze the data for private, non-commercial purposes"; no sharing, no display to others | ✅ public data | personal licence | EULA not read | internal use only | institutional |
| 14 | Data quality / completeness | manual review "errors or omissions may occur" | aggregated from "100+ sources" via VWAP, not exchange feeds; corrections possible at any time | official filings | ❓ | ❓ | ❓ | ❓ |

## Findings per criterion

### 1–2. Coverage and daily OHLCV

- **FMP**: per-plan market coverage is explicit. Starter = US only; Premium = "US, UK & Canada";
  Ultimate = "Full". No personal plan names EU or Nordic markets, so Nordic and continental
  coverage would require Ultimate and must be tested. FMP states 70,000+ securities on 60+
  exchanges.
- **EODHD**: one price plan covers all ~70 exchanges with 30+ years. US EOD is consolidated,
  regular session only. Updates 2–3 hours after close for most exchanges, ~15 minutes for
  NYSE/NASDAQ. Data is aggregated from 100+ sources (VWAP), not taken from exchange feeds.

### 3–4. Adjustments and corporate actions

Both providers offer raw OHLC and separately adjusted series, which matches the Phase 2 design
(store raw; derive adjusted series ourselves from `corporate_actions`).

- **EODHD**: `adjusted_close` is recomputed over the whole history when a new split or dividend
  arrives, so past adjusted values change. AlphaDesk must therefore **never store provider-adjusted
  prices as facts**; it stores raw OHLC and the corporate actions, and keeps the provider's
  adjusted close only for reconciliation. Optional dividend date fields are thin outside the US and
  Canada.
- **FMP**: `close` in the main endpoint is split-adjusted; truly raw prices come from the
  `non-split-adjusted` endpoint. The changelog records fixes to non-adjusted charts on split dates
  (Jan 2025), so split dates need regression tests.
- Neither documents **when** a corporate action became known (announcement time). Declaration date
  is the best proxy and is often missing outside North America; the test plan measures this.

### 5. Delisted securities and survivorship bias

- **FMP**: the delisted-companies endpoint is "only available for US-based companies". European
  survivorship-bias-free history is therefore **not documented**.
- **EODHD**: delisted tickers can be listed per exchange. EOD prices for all delisted tickers;
  fundamentals, splits and dividends only for delistings after 2018; "provided as is", may have
  gaps. Ticker-change history covers US exchanges only, from 2022. A renamed ticker returns an empty
  array under its old code.

### 6–8. Fundamentals, point in time and restatements (verified explicitly)

The brief asks not to assume PIT support from "historical fundamentals". Result:

| Provider | Publication timestamp | Original values kept after restatement | Verdict |
| --- | --- | --- | --- |
| FMP | `filingDate`, `acceptedDate` (US from EDGAR). FAQ: for international companies "filing dates are mapped to the report date" | Not documented; as-reported endpoints exist, FAQ says US only | **Not PIT for Europe.** US: usable timestamps, restatement history unverified |
| EODHD | `filing_date` on each period | **No**: "We provide only the current version of the data. A correction overwrites the existing record, and change timestamps are not stored." | **Not PIT.** Filing date helps against look-ahead on the first release only |
| SEC EDGAR | filing date and accession number for every reported fact; filings disseminated within seconds | Each filing's values stay attached to that filing (to verify with restated companies) | **PIT for US** |
| Tiingo | as-reported view uses filing date | as-reported vs latest-reported | PIT for US (paid add-on) |
| LSEG | time-stamped | "original data is never overwritten" | PIT incl. non-US; institutional pricing |

**Conclusion:** no affordable provider found offers true point-in-time fundamentals for European
companies. For the US, SEC EDGAR provides it for free. For Europe, AlphaDesk can only:
1. use the provider's filing date (where present and plausible) plus a documented, conservative
   availability lag, flagged as *reconstructed*, not true PIT; and
2. from the first day of ingestion, **snapshot fundamentals itself** (append-only, with
   `fetched_at`), so AlphaDesk builds a true PIT history going forward.

### 9. Analyst estimates

Both offer current consensus estimates. Neither documents historical snapshots (as known on a past
date). The Phase 2 table `fundamental_estimates` can only be filled going forward from AlphaDesk's
own snapshots. No current model needs estimates; this is not a selection criterion.

### 10. FX and GBX

- **EODHD** explicitly documents the GBX trap: London prices in pence, fundamentals currency GBX,
  dividends in GBP. This matches AlphaDesk's `quote_unit` design.
- **FMP** mentions pence only for peer market caps (changelog Sep 2026). GBX handling in prices and
  profiles is unverified.
- Provider FX rates are aggregated market quotes without a stated fixing time. AlphaDesk needs a
  documented observation time (`fx_rates.observed_at`). **Norges Bank** publishes NOK mid-rates
  around 16:00 CET on business days, history from 1960 (data API available); **ECB** reference
  rates (EUR base) are published around 16:00 CET. Both are free and official. Exact currency list
  and licence terms of Norges Bank's API were not visible on the pages read (JavaScript) and are in
  the test plan.

### 11. Reliability and limits

| | FMP | EODHD |
| --- | --- | --- |
| Rate limit | 300 (Starter), 750 (Premium), 3000 (Ultimate) calls/min | 1,000/min, 100,000/day (resets midnight GMT) |
| Call cost | 1 call per request regardless of range | 1 per EOD/dividend/split request, 10 per fundamentals request, 100+ per bulk request |
| Other limits | bandwidth 20/50/150 GB per rolling 30 days; >5-year ranges need paging; bulk only on Ultimate | — |
| SLA | Enterprise only (99.9 %) | none on personal plans |
| Refunds / trial | no trial; cancel to free plan | free plan (20 calls/day) and `demo` key; payments non-refundable |

Daily need estimate (2,000–3,000 instruments in the US+Europe mid/large-cap universe): one EOD
request per instrument per day plus bulk options is far below either limit. A one-off backfill of
fundamentals for 3,000 instruments on EODHD costs ~30,000 calls (one day's quota).

### 12. Pricing and scalability

| Option | Monthly | Annual | Covers |
| --- | --- | --- | --- |
| FMP Premium | $69 | ≈ $588 | US, UK, Canada only: **insufficient** (no Nordics/EU) |
| FMP Ultimate | $139 | ≈ $1,188 | "Full" coverage (to be verified), bulk |
| EODHD EOD All-World + Fundamentals | $19.99 + $59.99 | $199 + $599.90 | All exchanges, fundamentals (EOD plan required separately) |
| EODHD All-in-One | $99.99 | $999.90 | Everything incl. calendar/trading hours API |
| SEC EDGAR, Norges Bank, ECB | free | free | US PIT fundamentals; official FX |

Both fit a private budget. Commercial (display/redistribution) licences are quote-only for both;
AlphaDesk does not need one as long as it stays a one-person tool.

### 13. Licensing

- **EODHD**: personal plans allow storing and analysing data privately; forbid sharing the account,
  showing data or derived results (rankings, signals) to anyone else, and any business use. This fits
  AlphaDesk exactly as specified (one private investor, NOK < 250,000). It would **not** allow
  showing AlphaDesk's screens to others.
- **FMP**: personal licence for "personal, non-business and non-commercial purposes". The
  acceptable data use policy, as read, prohibits "storing or caching data to accumulate it". AlphaDesk
  stores all raw data append-only by design, so this clause is a **blocker until FMP confirms in
  writing** that a private local store is allowed.
- Both forbid redistribution. This matches the existing non-goal "displaying provider data to other
  users (licensing)".

### 14. Data quality

Neither provider publishes quality metrics. EODHD states that bars, splits and dividends "can be
corrected" with no fixed window and that history completeness is not guaranteed. FMP states errors
or omissions may occur. Quality must therefore be **measured**, not assumed: see the test plan.

## Limitations of this evaluation

- Based on public documentation only. Behaviour of real payloads (field presence, GBX, corrections,
  delisted coverage outside the US) is unverified until the test plan is executed.
- Some FMP terms (data-use, AI and market-data policies) were available only as a summary of the
  long terms page; the storage clause must be read in full and confirmed with FMP.
- Sharadar field definitions, Norgate EULA and Norges Bank API licence were not readable on the
  pages fetched.
- Prices were read on 2026-11-30; a time-limited EODHD discount ends 2026-12-01 and was ignored.

## Unresolved questions

1. **FMP**: does personal use allow storing all fetched data permanently in a private database? (blocking)
2. **FMP Ultimate**: exactly which European and Nordic exchanges are covered ("Full")?
3. **FMP**: are European delisted companies available anywhere (endpoint is US only)?
4. **FMP**: does the stable API provide historical daily FX, and from when?
5. **EODHD**: how complete is delisted European history (EOD only before 2018)?
6. **EODHD**: how plausible are `filing_date` values for European companies (vs actual report dates)?
7. **Both**: how often are historical raw prices, splits and dividends corrected after publication? (measure)
8. **Both**: are corporate-action declaration dates present for European companies?
9. **Norges Bank**: currency list, API format and reuse terms.
10. **SEC EDGAR**: confirm that companyfacts keeps the originally filed value alongside restated values (test with a known restatement).

## Sources

All accessed 2026-11-30.

FMP
- Pricing (personal, markdown): https://site.financialmodelingprep.com/api/pricing-md
- Commercial plans: https://site.financialmodelingprep.com/pricing-plans?planType=commercial
- FAQ: https://site.financialmodelingprep.com/faqs
- Terms of service: https://site.financialmodelingprep.com/terms-of-service
- Stable API index: https://site.financialmodelingprep.com/developer/docs/stable
- Income statement: https://site.financialmodelingprep.com/developer/docs/stable/income-statement
- Delisted companies: https://site.financialmodelingprep.com/developer/docs/stable/delisted-companies
- Changelog: https://site.financialmodelingprep.com/developer/docs/changelog
- Third-party field mapping (Kaxanuk Data Curator): https://kaxanuk-data-curator.readthedocs.io/en/stable/data_providers/financial_modeling_prep.html

EODHD
- Pricing: https://eodhd.com/pricing
- Plans help: https://eodhd.com/help/plans
- Personal use: https://eodhd.com/help/personal-use
- Commercial use: https://eodhd.com/help/commercial
- Commercial vs personal: https://eodhd.com/financial-apis/commercial-vs-personal-license-use
- Terms and conditions: https://eodhd.com/financial-apis/terms-conditions
- Methodology: https://eodhd.com/help/methodology
- Fundamentals API: https://eodhd.com/financial-apis/stock-etfs-fundamental-data-feeds
- EOD prices API: https://eodhd.com/financial-apis/api-for-historical-data-and-volumes
- Splits and dividends API: https://eodhd.com/financial-apis/api-splits-dividends
- Delisted data: https://eodhd.com/financial-apis/delisted-stock-companies-data
- Exchanges API: https://eodhd.com/financial-apis/exchanges-api-list-of-tickers-and-trading-hours
- Forum, adjusted vs close: https://forum.eodhd.com/t/adjusted-close-versus-close/507

Official sources
- SEC EDGAR APIs: https://www.sec.gov/search-filings/edgar-application-programming-interfaces
- Accessing EDGAR data (fair access, User-Agent): https://www.sec.gov/os/accessing-edgar-data
- Norges Bank exchange rates: https://www.norges-bank.no/en/topics/statistics/exchange_rates/
- Norges Bank exchange rate FAQ: https://www.norges-bank.no/en/topics/statistics/exchange_rates/valutakursar-faq/
- Norges Bank open data: https://www.norges-bank.no/en/topics/statistics/open-data/
- ECB euro reference rates: https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html

Alternatives
- Norgate packages: https://norgatedata.com/stockmarketpackages.php
- Sharadar via QuantRocket: https://www.quantrocket.com/docs/data/fundamental/sharadar/ and https://www.quantrocket.com/pricing/data/sharadar
- SimFin prices: https://simfin.com/en/prices
- Tiingo fundamentals: https://www.tiingo.com/products/fundamental-data-api
- LSEG point-in-time fundamentals: https://www.lseg.com/en/data-analytics/financial-data/company-data/fundamentals-data/point-in-time-fundamentals
