# Data source evaluation (Phase 3A, free sources only)

Status: **research only.** No account was created, no API key used, no data downloaded and no
automated request sent to any data source. Statements come from public pages read on
**2026-11-30**, with the price sources re-checked on **2026-12-01** (links in
[Sources](#sources)). Each finding is marked as one of:

- **Verified**: stated on the source's own page (official documentation or terms), quoted or
  closely paraphrased.
- **Assessment**: AlphaDesk's own judgement or a third-party description. Not a fact until tested.
- **Unresolved**: the pages read do not answer it. Listed in [Unresolved questions](#unresolved-questions)
  and in the test plan.

Companion documents: [`DATA_PROVIDER_TEST_PLAN.md`](DATA_PROVIDER_TEST_PLAN.md),
[`DATA_PROVIDER_RECOMMENDATION.md`](DATA_PROVIDER_RECOMMENDATION.md). This is not legal advice.

## Binding requirements (owner decision D-030)

1. **Data budget: 0 NOK, permanently.** All market data comes from free sources. No paid APIs,
   subscriptions, data licences or trials that need payment. Paid sources are not a fallback and
   not a future upgrade path, and nothing may be built that assumes a later purchase.
2. **Market universe: the United States and all of Europe** (UK; the Nordics: Norway, Sweden,
   Denmark, Finland; the rest of Europe). Coverage is attempted everywhere and reported honestly
   per market. No market is removed without the owner's approval.
3. **Free access is not permission.** Four permissions are assessed separately for every
   source: (1) automated retrieval, (2) permanent local storage, (3) use in a private application,
   (4) creating derived datasets (indicators, scores, adjusted series). A source can be a
   production dependency only if all four are allowed by its terms or by written permission.
   Where any is unclear or denied, the source stays **licence permission unresolved** and is not
   used for automated retrieval. AlphaDesk never circumvents rate limits, blocks, CAPTCHAs or
   access controls, and never accepts a legal or licence risk on the owner's behalf.
4. **Quality over coverage.** AlphaDesk would rather show fewer reliable candidates than many
   candidates based on weak or misleading data.

The first version of this document evaluated paid providers (FMP, EODHD and others). Their paid
plans are excluded by requirement 1 and are not kept as fallbacks or recommendations. Where a
provider offers a genuinely free plan (no payment, no expiring trial), that free plan is assessed
below on its own terms, without any assumption of a later upgrade.

## What AlphaDesk needs

Derived from the product spec and the Phase 2 schema ([`DATA_MODEL.md`](DATA_MODEL.md)):

| Need | Why | Phase 2 table |
| --- | --- | --- |
| Raw (unadjusted) daily OHLCV, US + UK + Nordics + rest of Europe | Prices stored as delivered; adjusted series derived by AlphaDesk | `daily_prices` |
| Splits and dividends with ex-date, unadjusted amount and, ideally, announcement date | Point-in-time adjusted series need `available_at` per action | `corporate_actions` |
| Delisted securities with history | Survivorship-bias-free universe | `instruments.delisted_on`, `universe_snapshots` |
| Identifiers (ISIN, CIK, LEI) and ticker history | A ticker is not an identity | `instrument_listings`, `instrument_identifiers` |
| Fundamentals with **when they became public**, and original values after restatements | No look-ahead | `fundamentals.published_at`, restatement rows |
| Daily FX for USD, EUR, GBP, SEK, DKK, CHF vs NOK, with publication time | NOK valuation, USD thresholds | `fx_rates` |
| Exchange calendars with session close times | Prices are rejected without them (D-028) | `exchange_trading_days` |
| GBX vs GBP stated | Quote unit (D-023) | `instrument_listings.quote_unit` |

## Sources evaluated

| Source | Data | Kind |
| --- | --- | --- |
| **Yahoo Finance via yfinance** | Daily prices, dividends, splits | Unofficial open-source library over Yahoo's web endpoints |
| **Stooq** | Daily prices | Free website, CSV download |
| **Free API plans**: EODHD Free, Alpha Vantage free key, Tiingo Starter, Massive (Polygon.io) Stocks Basic, Twelve Data Basic | Daily prices | Free tiers of commercial APIs (paid plans excluded) |
| **Euronext website** (incl. Oslo Børs) | Daily prices shown on the web | Exchange website |
| **SEC EDGAR** | US filings and XBRL fundamentals | Official US regulator, documented API |
| **filings.xbrl.org** | European (ESEF) and UK (UKSEF) annual reports in XBRL | Free index run by XBRL International |
| **ESMA ESAP** | Future EU single access point | Official, not public until July 2027 |
| **FCA National Storage Mechanism** | UK regulated announcements and annual reports | Official UK OAM |
| **National OAMs and exchange news** (Oslo, Stockholm, Copenhagen, Helsinki, other EU) | Regulated announcements with publication times | Official or exchange-run |
| **Company investor-relations pages** | Reports and press releases | Issuer's own publication |
| **Norges Bank** | NOK exchange rates | Official central bank, documented API |
| **ECB** | EUR reference rates | Official central bank, documented API |
| **Official exchange holiday notices** | Trading calendars and early closes | Official, mostly web pages |

## Comparison matrix

Legend: ✅ verified on the source's own page · ⚠️ verified with a documented limitation ·
❌ verified as not available or not permitted · ❓ unresolved (test or ask).

| Criterion | Yahoo / yfinance | Stooq | SEC EDGAR | filings.xbrl.org (ESEF) | FCA NSM | Norges Bank | ECB |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Cost | free | free | free | free | free | free | free |
| Official, documented API | ❌ unofficial library | ❌ "There is no API" (third party) | ✅ | ✅ JSON-API | ❌ none today (planned) | ✅ SDMX REST | ✅ SDMX REST |
| Terms allow automated retrieval | ❌ ToS: no automated collection "without our express, prior permission" | ❓ site disallows robots; terms not readable | ✅ fair-access policy, 10 req/s | ✅ "no restrictions on the ways that the data can be used" | ❓ "any lawful purpose"; Acceptable Use Policy not read | ✅ "may be used freely", no authentication; NLOD 2.0 | ❓ copyright/reuse page not read |
| Terms allow private local storage | ❓ no storage clause; bans databases that substitute the service | ❓ | ✅ public data | ✅ | ✅ "any lawful purpose" | ✅ NLOD 2.0 | ❓ |
| US + Europe coverage | ❓ broad (assessment), per exchange to test | ❓ US, UK, DE, PL, HU, JP named by third parties; Nordics not found | US filers only | ⚠️ incomplete; Germany, Ireland missing | UK only | NOK rates | EUR rates |
| Raw (unadjusted) OHLC | ⚠️ `auto_adjust=False` gives **split-adjusted** OHLC + `Adj Close` | ❓ third parties disagree; possibly adjusted only | — | — | — | — | — |
| Splits / dividends | ⚠️ ex-date series; announcement date ❓ | ❓ | — | — | — | — | — |
| Delisted history | ❓ (assessment: often removed) | ❓ not found | ✅ filings stay (companies keep CIK) | ✅ old filings stay | ✅ archive | — | — |
| Publication time | — | — | ✅ filing date; acceptance time ❓ field name | ⚠️ "added" = index date; filing date ❓ | ❓ not described per document | ✅ ~16:00 CET | ✅ ~16:00 CET |
| Original value after restatement | — | — | ⚠️ each filing keeps its values (to verify) | ✅ per filing | ✅ per filing | — | — |
| Status | **technically evaluated – licence permission unresolved** | licence permission unresolved | permitted | permitted | manual until AUP read | permitted | cross-check after terms read |
| Stability risk | high: endpoint and terms can change | high: no API, CAPTCHA | low | medium: volunteer index, may lag | low | low | low |

## Findings per source

### Yahoo Finance via yfinance

**Status: technically evaluated – licence permission unresolved.** Yahoo is a potential source,
not an approved production dependency. No automated Yahoo downloads, backfills or ingestion until
Yahoo gives permission or a permitted access method is established.

**Verified (yfinance README, PyPI, yfinance docs):**
- yfinance "is **not** affiliated, endorsed, or vetted by Yahoo, Inc." and "uses Yahoo's publicly
  available APIs, and is intended for research and educational purposes". It tells users to read
  Yahoo's terms "for details on your rights to use the actual data downloaded", and states "the
  Yahoo! finance API is intended for personal use only" (the library's statement, not Yahoo's).
- Licence of the library: Apache. Latest release on PyPI: 1.8.0 (2026-11-03); frequent releases
  (1.5.2 July, 1.6.0 and 1.7.0 August 2026), which signals that Yahoo's endpoints change often.
- `history()` and `download()` return prices **adjusted for splits and dividends by default**
  (`auto_adjust=True`). With `auto_adjust=False` the OHLC is Yahoo's **split-adjusted** price plus
  an `Adj Close` that also includes dividends. Truly unadjusted historical OHLC is not documented.
- `repair=True` tries to fix "a variety of price errors caused by Yahoo": missing split or dividend
  adjustments, unexplained split-like jumps, missing rows or volume, 100x currency errors, and
  dividend errors (duplicates, wrong size, wrong ex-date). The docs say "Only US market data
  appears perfect", and dividend repair has false positives.
- Only timezone data and cookies are cached locally by the library, not prices.
- Exchange suffixes appear in examples (`.L`, `.OL`, `.ST`, `.DE`, `.SW`, `.HK`); a complete
  suffix list is not documented.

**Verified (Yahoo Terms of Service, worldwide version; Yahoo Finance is provided by Yahoo Finance
LLC in the US):**
- Users may not "access or collect data, or attempt to access or collect data, from our Services
  using any automated means" (robots, spiders, scrapers, data mining tools) "for any purpose
  without our express, prior permission".
- No use of data "to create any database, archive, mobile application, data feed, widget" that
  competes with or substitutes for the Services.
- No commercial use unless expressly stated; no reproduction or distribution without written
  permission; no "high volume activity without our prior written consent".
- No explicit clause on storing data for private use. The Developer API terms (rate limits "at
  Yahoo's absolute and sole discretion"; 24-hour storage limit for *user* data) do not name Yahoo
  Finance market data, and no current official Yahoo Finance data API was found.

**Assessment:**
- yfinance automates retrieval from Yahoo. The ToS prohibit that without express prior permission.
  AlphaDesk's private, non-commercial, low-volume use does not by itself remove the conflict.
  Therefore Yahoo is **not a permitted source**. Its status stays "licence permission unresolved"
  until Yahoo grants written permission. The owner has not accepted this risk, and it will not be
  accepted on the owner's behalf.
- A private append-only price store is arguably not a "competing" database, but this is an
  interpretation, not a permission.
- Data quality concerns to test: split-adjusted rather than raw history (raw must be reconstructed
  from the split list, see the recommendation), delisted tickers often missing, European volumes
  probably primary-exchange only, occasional 100x unit errors (GBX/GBP), dividend errors outside
  the US.

### Stooq

**Verified:** nothing from stooq.com itself. Every stooq.com page refused automated reading
(robots disallowed), including the help and database pages. No terms of use were read.

**Assessment (third-party sources, roughly 2022, possibly outdated):**
- QuantStart: "There is no API for Stooq." Bulk files are downloaded through the website after a
  CAPTCHA. About 21,000 securities and ETFs; some US daily history over 30 years. Symbols use
  suffixes (`AAPL.US`, `AV.UK`; Chartoasis also lists `.DE`, `.JP`, `.HU`). Close is described as
  adjusted, with "no separate unadjusted data"; Chartoasis describes an option to skip dividend and
  split corrections that "does not have an effect in every case". The sources disagree.
- Nordic and most continental exchanges were not found in any readable source.
- pandas-datareader has a Stooq reader, but its documentation is inconsistent on history depth.

**Status: licence permission unresolved.** Re-checked on 2026-12-01 under the same four
permissions: no Stooq terms of use could be found or read (stooq.com refuses automated reading; a
web search found no published terms). All four permissions are therefore unresolved.

**Conclusion:** Stooq cannot be a production dependency. Automated access appears to be blocked
(robots, CAPTCHA), which AlphaDesk will not circumvent. At most it can be a **manual control
source**: the owner downloads a file in a browser after reading Stooq's terms, and AlphaDesk
compares a sample. Terms: unresolved.

### Free API plans (re-evaluated 2026-12-01)

Only the free plans are assessed. Each is free of charge with a free account and, where noted, a
free API key; none is a trial that requires payment. Their paid plans are out of scope (D-030).

**EODHD Free (verified, EODHD help pages and terms):** 20 API calls per day; 1 year of history for
end-of-day prices, splits and dividends; "limited features"; exchanges covered by the free plan
not stated. Terms for non-professional users: "Non-Professional users may store, manipulate and
analyse the data for private, non-commercial purposes", including raw responses and databases,
also after cancellation; software "that runs for you alone, including quantitative research,
backtesting, screening, rankings" is personal use; "Derived research outputs may be created and
kept indefinitely". Nothing may be shown to anyone else. Not stated whether these permissions
apply to the free plan in the same way (the help pages speak of subscriptions). Data is aggregated
from 100+ sources, not exchange feeds. **Assessment:** the clearest permissions of any price
source found, but 20 calls a day and 1 year of history cannot cover even the 100-instrument test
universe daily, so it is at most a permitted control sample, not a primary source. AlphaDesk must
not be designed around a later paid upgrade.

**Alpha Vantage free key (verified, terms and documentation):** 25 requests per day;
`TIME_SERIES_DAILY` is raw (as-traded) OHLCV but the free key gets only the latest 100 data points
("compact"); full history and the adjusted endpoint with splits and dividends are premium. Examples
show London (`TSCO.LON`) and Xetra (`MBG.DEX`); Nordic and other exchanges not documented. Terms
grant "personal, non-commercial use"; automated retrieval, storage and derived data are not
addressed; the licence is revocable. **Assessment:** insufficient (100 days, 25 requests) and
storage and derived-data permissions unresolved.

**Tiingo Starter (verified, pricing and terms):** $0 plan, 50 requests per hour, 1,000 per day,
500 symbols per month; US and Chinese equities only; raw and adjusted prices with dividends and
splits. Terms: on Starter "you may not write, save, archive, back up, or otherwise retain Tiingo
Data in any persistent or durable storage", and "A Starter Plan or Trial Plan does not permit
persistent storage of Derived Products". Starter is described as a plan to "evaluate the Services
before purchasing". **Excluded:** permanent storage and derived datasets are prohibited, and no
European coverage.

**Massive (formerly Polygon.io) Stocks Basic (verified, individuals terms, market data terms,
knowledge base):** free tier, 5 requests per minute, end-of-day only (not the current day); a
"grouped daily" request returns one daily bar per US stock for a date. US only in the pages read;
history depth, delisted coverage, dividends and splits on the free plan not found. Terms: use
"solely for your own personal, non-commercial, and non-business purposes"; "You may use supported
interfaces to build and run your own personal applications and analyses" (private application:
yes); licence to "access, download, store and use the Information included in your plan"
(storage: yes while licensed), but when the licence ends the data must be deleted "within thirty
(30) days", including stored copies (permanent storage: **no**, only while the account and plan
last). Derived data: own analyses "that do not contain Information" are allowed, but data that can
be "recalculated or re-engineered" remains licensed Information, so stored adjusted prices or
indicators are tied to the same licence. **Assessment:** the most promising permitted source for
**US** prices, with two limits: storage is conditional on keeping the free plan, and history
depth and survivorship coverage are unknown. No European coverage.

**Twelve Data Basic (verified, terms, pricing, support articles):** free, 8 requests per minute,
800 per day, 3 markets (which ones not listed); "not licensed for commercial use". Its EOD article
lists Oslo, Stockholm, Copenhagen, Helsinki, Italy and others as exchanges that "require a license
or are not supported". Dividends and splits: "No" on Basic per the pricing table. Terms allow
storing data "solely for Internal Use" but prohibit storing "beyond permitted timeframes specified
in the Documentation" (not read) and require deletion within 30 days after termination; derived
data allowed if it "cannot be reverse-engineered". **Assessment:** permanent storage unresolved,
Nordic coverage missing, no corporate actions on the free plan. Not usable.

### Euronext website (incl. Oslo Børs)

**Verified (delayed-data terms PDF, index data page):** Euronext makes trade data available free of
charge 15 minutes after publication (MiFIR Article 13); "The right to Use the Data is free of
charge", but it "may not be further distributed" without a licence. Index data needs a licence for
commercial use. **Partly verified (website terms, read only as an extracted summary):** robots and
automated tools are "strictly prohibited", systematic retrieval to build databases is prohibited,
and only one temporary copy for personal, non-commercial use is allowed. **Assessment:** automated
scraping the Euronext website is not approved, because the website terms (read only as a
summary) prohibit robots; whether that covers the delayed-data file service is not stated. The MiFIR free-of-charge delayed data is a
legal basis worth asking Euronext (and Nasdaq Nordic, LSE, Deutsche Börse, SIX) about in writing,
but no page read grants automated access to daily OHLCV. The delayed-data file service, the
agreements page ("not usually required" for internal, non-commercial use of delayed data) and the
EMDA definitions are assessed in [`FREE_MARKET_DATA_FEASIBILITY.md`](FREE_MARKET_DATA_FEASIBILITY.md).
EuroCTP (the EU consolidated tape) is assessed there as well.

### The four permissions per source

✅ allowed by the terms · ⚠️ allowed with a condition · ❌ prohibited · ❓ not addressed or not
readable.

| Source | 1. Automated retrieval | 2. Permanent storage | 3. Private application | 4. Derived datasets | Coverage fit | Status |
| --- | --- | --- | --- | --- | --- | --- |
| Yahoo / yfinance | ❌ without express prior permission | ❓ | ❓ (non-commercial only) | ❓ (no substitute databases) | US + Europe (to test) | **Licence permission unresolved** |
| Stooq | ❓ (robots disallowed, CAPTCHA) | ❓ | ❓ | ❓ | partial (third-party info) | **Licence permission unresolved** |
| EODHD Free | ✅ (API) | ✅ private, non-commercial | ✅ | ✅ for own use | 20 calls/day, 1 year | Permitted (free-plan scope to confirm); **capacity insufficient** |
| Alpha Vantage free | ❓ | ❓ | ✅ personal, non-commercial | ❓ | 25 calls/day, 100 days | Unresolved; insufficient |
| Tiingo Starter | ⚠️ | ❌ | ✅ internal only | ❌ persistent | US only | **Excluded** |
| Massive Stocks Basic | ✅ (API, within rate limits) | ⚠️ only while the free plan lasts; delete within 30 days after | ✅ | ⚠️ results without licensed data | **US only** | **Conditional – not implementation-ready** (deletion mechanism needed first) |
| Twelve Data Basic | ⚠️ within limits | ❓ timeframes in docs not read | ✅ personal/internal | ⚠️ if not reverse-engineerable | no Nordics; no corporate actions | Unresolved; insufficient |
| Euronext website | ❌ robots (website terms, summary only) | ❓ (summary: database retrieval prohibited; not verified) | ⚠️ personal only | ❓ (summary only) | Euronext markets | **Not approved for implementation – permission unresolved** |
| Euronext delayed-data files (MiFIR) | ❓ (scripted download not addressed) | ❓ | ✅ display; ❓ non-display | ❓ internal; ❌ distribution | Euronext markets | **Not approved for implementation – permission unresolved**; see feasibility analysis and request R2 |
| SEC EDGAR | ✅ (10 req/s, User-Agent) | ✅ public data | ✅ | ✅ | US fundamentals | Permitted |
| Norges Bank | ✅ ("may be used freely") | ✅ NLOD 2.0 | ✅ | ✅ NLOD 2.0 | NOK FX | Permitted |
| filings.xbrl.org | ✅ ("no restrictions") | ✅ | ✅ | ✅ | EU/UK annual reports (incomplete) | Permitted |
| FCA NSM | ❓ (AUP not read) | ✅ "any lawful purpose" | ✅ | ✅ | UK reports | Manual until AUP read |
| ECB | ❓ (reuse terms not read) | ❓ | ❓ | ❓ | EUR FX | Cross-check after terms read |

### SEC EDGAR (US fundamentals)

**Verified (SEC pages):**
- `data.sec.gov` JSON APIs without authentication or API key: `submissions/CIK##########.json`
  (filing history), `api/xbrl/companyfacts/`, `companyconcept/` and `frames/`. Free.
- Fair access: at most 10 requests per second, and a User-Agent that identifies the requester.
- Submissions update in under a second, XBRL APIs in under a minute; nightly bulk ZIPs
  (`companyfacts.zip`, `submissions.zip`).
- EDGAR accepts filings 06:00–22:00 ET; filings after 17:30 ET are disseminated the next business
  day.
- `company_tickers.json` maps current tickers to CIKs (current only, not historical).

**Assessment / unresolved:**
- Each XBRL fact carries the filing it came from (accession, form, filed date). Whether
  companyfacts keeps an originally reported value next to later restated values must be confirmed
  with a known restatement (test D5). The exact acceptance time field in `submissions` is to be
  confirmed (test D2).
- US fundamentals from EDGAR can be truly point in time from ~2009 (XBRL) onward.
- Delisted US companies keep their CIK and filings, which helps survivorship-free fundamentals,
  but EDGAR has no price data and no historical ticker list.

### European fundamentals

**ESEF and filings.xbrl.org (verified):**
- filings.xbrl.org indexes Inline XBRL filings under ESEF and UKSEF, with xBRL-JSON per filing and
  a JSON-API at `https://filings.xbrl.org/api/filings`.
- "the repository is not complete"; Germany and Ireland are named as missing; filings are left out
  where the LEI or filing date cannot be determined automatically; the index may lag the official
  collection body by "a significant delay".
- The "added" date is when the filing entered the index, and the report date is inferred from the
  tagged facts. Neither is a publication time.
- Terms: "At present, there are no restrictions on the ways that the data can be used."
- UK (FCA): structured annual financial reports are mandatory for financial years beginning on or
  after 1 January 2021; annual reports only.

**ESMA ESAP (verified):** collection began July 2026; public access "by July 2027"; phase 1 covers
Transparency Directive, Prospectus and Short-selling information. No API is described yet. ESAP
cannot be used in Phase 3.

**FCA NSM (verified):** official store of UK regulated information and annual reports; free
search, view, download and CSV export of search results; no public API today (a future FCA system
will have one). Terms: "any lawful purpose", free of charge, no availability guarantee. New tagged
reports download as xBRL-JSON and xBRL-CSV since June 2026. The NSM "is not a real-time provision
of information".

**National OAMs (partly verified):** in Finland the Helsinki stock exchange runs the OAM (FIN-FSA,
verified). Oslo Børs company announcements are in the Euronext company news archive (page exists;
terms and automation not checked). Sweden, Denmark and the other EU OAMs were **not checked**.

**Company IR pages (assessment):** reports and press releases usually carry a publication date and
often a time, but formats differ per company, many reports are PDF only, and site terms vary. Not
suitable for automated bulk use; usable for manual verification samples.

**Assessment for Europe:**
- **Machine-readable and structured:** annual reports in ESEF/UKSEF (via filings.xbrl.org or the
  NSM), from roughly financial year 2020/2021 (UK verified; EU start year to verify). Switzerland
  is outside the EU and ESEF, so Swiss companies (e.g. Nestlé, Roche, Novartis) have **no
  structured free source** found.
- **PDF only:** most quarterly and half-year reports. Not processed automatically in Phase 3.
- **Documented publication timestamp:** the regulated announcement on the OAM or exchange news
  service (whether a time is shown: to test per country). The XBRL index dates are not
  publication times.
- **Reconstructed:** where only the report date or period end is known, the statutory deadline is
  the latest legal publication date (Transparency Directive: annual report within four months,
  half-year report within three months of period end).
- No free source gives true point-in-time European fundamentals. European Fundamental Quality will
  rest on **annual** data only, with known publication time for a subset and reconstructed or
  first-observed availability for the rest.

### FX: Norges Bank (primary) and ECB (secondary)

**Norges Bank (verified):** about 40 currencies as middle rates, published around 16:00 CET on
business days, history from 1960. SDMX REST API, example
`https://data.norges-bank.no/api/data/EXR/B.USD.NOK.SP` with `format=csv`, `csv-ts`, Excel, plus XML
and JSON listed on data.norge.no. "kan fritt benyttes og krever ingen autentisering" (may be used
freely, no authentication); licence NLOD 2.0 (data.norge.no). Rates are indicative.
Unresolved: unit multiplier for currencies quoted per 100 units, and rate limits.

**ECB (verified):** 29 currencies per euro (incl. USD, GBP, SEK, DKK, CHF, NOK), published around
16:00 CET on working days except TARGET closing days, based on a concertation around 14:10–14:15
CET. "for information purposes only", not for transactions. API base
`https://data-api.ecb.europa.eu/service/data/` (example `EXR/M.USD.EUR.SP00.A`, `format=csvdata`).
Unresolved: the ECB reuse/copyright terms were not read. ECB is used as a cross-check only until
read.

NOK is the presentation currency. A cross rate via EUR (ECB) is used only for checks, never to fill
a missing Norges Bank rate silently.

### Exchange calendars

No free official API was found that covers all target exchanges with session close times and early
closes. Exchanges publish holiday and early-close notices on their websites (assessment; pages and
terms not yet read). Calendars are small and change once a year, so they can be entered from those
notices with a source reference per row. Open-source calendar libraries may be used as a
cross-check only after their licence is read (unresolved).

## Price data: what is realistic

| Need | Free option | Status |
| --- | --- | --- |
| US daily OHLCV | Massive Stocks Basic | Conditional – not implementation-ready: personal use; no permanent storage after the licence ends; deletion mechanism needed; history depth and delisted coverage to test |
| US daily OHLCV | Yahoo via yfinance | Technically evaluated – licence permission unresolved |
| European daily OHLCV | Yahoo via yfinance | Technically evaluated – licence permission unresolved |
| European daily OHLCV | Stooq, Euronext (website and delayed-data files), Twelve Data Basic, Alpha Vantage free | Unresolved or insufficient; Euronext: not approved for implementation – permission unresolved |
| Small permitted control sample | EODHD Free (20 calls/day, 1 year) | Permitted for private use; far too small for production |
| Manual control | Official exchange pages, Stooq browser download | Manual only, terms per site |
| Corporate actions | Yahoo (unresolved); exchange notices, OAMs and company reports | Manual official sources only |
| Delisted history | none found that is free and permitted | Survivorship risk |

**Bottom line:** with a 0 NOK budget there is currently **no free and permitted source for daily
OHLCV covering the US and Europe.** For the US, Massive Stocks Basic is a candidate with status
Conditional – not implementation-ready: storage ends with the free licence, and an approved
deletion mechanism is needed first. For Europe, no compliant automated source was
found. **The price-data requirement remains unresolved.** Everything else in the architecture
(US fundamentals, FX, European annual reports, calendars) has a clean free source.

## Universe and survivorship

- No free source of historical index membership or historical market capitalisation for the US and
  Europe was found.
- US: EDGAR keeps filings of delisted companies, and shares outstanding are reported in filings.
- Europe: shares outstanding only from annual reports.
- Assessment: a survivorship-free universe **before** AlphaDesk's own first snapshot cannot be
  reconstructed reliably for free. From the first ingestion day, AlphaDesk stores its own
  `universe_snapshots` and builds survivorship-free history forward. Backtests over earlier periods
  must be labelled as survivorship-biased.

## Limitations of this evaluation

- Based on public documentation only; no data was retrieved.
- Stooq's own pages could not be read; its facts are third-party and dated.
- ECB reuse terms, the FCA Acceptable Use Policy, national OAM terms (Sweden, Denmark, other EU)
  and exchange calendar pages were not read.
- yfinance behaviour (delisted symbols, European volumes, GBX) is from documentation only.

## Unresolved questions

1. **European daily prices (blocking):** no free source found that permits automated retrieval,
   permanent storage, private-application use and derived datasets. Paths that stay within the
   rules: written permission from Yahoo, Stooq or an exchange (Euronext/Oslo Børs, Nasdaq Nordic,
   LSE, Deutsche Börse, SIX), possibly based on MiFIR free-of-charge delayed data.
   - **Yahoo**: will Yahoo give written permission for low-volume automated retrieval and private
     storage? Without it, Yahoo stays "licence permission unresolved".
   - **Massive Stocks Basic**: history depth, delisted coverage, raw vs adjusted default, dividends
     and splits on the free plan; what happens to stored data if the free plan ends.
   - **EODHD Free**: do the private-storage permissions apply to the free plan, and which exchanges
     does it include?
2. **Yahoo**: are delisted tickers and their history available? Are European volumes
   consolidated? Is GBX consistent?
3. **Stooq**: what do the terms say about personal use, automated download and storage? Which
   European exchanges are covered? Are prices adjusted?
4. **SEC EDGAR**: does companyfacts keep original values next to restated ones? Which field holds
   the acceptance time?
5. **filings.xbrl.org**: does the API expose the OAM filing date? Which countries are covered, and
   from which year?
6. **OAMs**: do Oslo, Stockholm, Copenhagen and Helsinki announcement services show an exact
   publication time, and do their terms allow automated reading?
7. **Swiss companies**: is there any free structured source? (none found)
8. **Norges Bank**: unit multiplier (per 100 units) and rate limits.
9. **ECB**: reuse terms.
10. **Calendars**: official holiday and early-close pages per exchange; licence of open-source
    calendar libraries.

## Sources

All accessed 2026-11-30.

Yahoo / yfinance
- yfinance README: https://raw.githubusercontent.com/ranaroussi/yfinance/main/README.md
- yfinance on PyPI: https://pypi.org/project/yfinance/1.4.0/ (release history shows 1.8.0)
- Price adjustment: https://ranaroussi.github.io/yfinance/advanced/price_adjustment.html
- Price repair: https://ranaroussi.github.io/yfinance/advanced/price_repair.html
- Caching: https://ranaroussi.github.io/yfinance/advanced/caching.html
- Yahoo Terms of Service: https://legal.yahoo.com/xw/en/yahoo/terms/otos/index.html
- Yahoo Developer API Terms: https://legal.yahoo.com/us/en/yahoo/terms/product-atos/apiforydn/index.html
- Yahoo Developer Network guidelines: https://legal.yahoo.com/us/en/yahoo/guidelines/ydn/index.html

Free API plans and exchange sites (read 2026-12-01)
- EODHD plans: https://eodhd.com/help/plans
- EODHD storage: https://eodhd.com/help/storage
- EODHD personal use: https://eodhd.com/help/personal-use
- EODHD terms: https://eodhd.com/financial-apis/terms-conditions
- Alpha Vantage terms: https://alphavantage.co/terms_of_service
- Alpha Vantage premium: https://www.alphavantage.co/premium
- Alpha Vantage documentation: https://www.alphavantage.co/documentation/
- Tiingo developer appendix: https://www.tiingo.com/documentation/appendix/developers
- Tiingo about, pricing, end-of-day and terms: https://www.tiingo.com/about , https://www.tiingo.com/about/pricing , https://www.tiingo.com/documentation/end-of-day , https://www.tiingo.com/tos
- Massive individuals terms: https://massive.com/individuals-terms-of-service
- Massive market data terms: https://massive.com/legal/market-data-terms-of-service
- Massive free plan article: https://massive.com/knowledge-base/article/on-the-free-basic-plan-when-can-i-pull-the-previous-trading-days-data
- Twelve Data terms: https://twelvedata.com/terms
- Twelve Data pricing: https://twelvedata.com/pricing.md
- Twelve Data EU equities: https://support.twelvedata.com/en/articles/12656239-eu-equities-data
- Twelve Data end of day: https://support.twelvedata.com/en/articles/12682324-end-of-day-pricing-market-data
- Euronext terms of use: https://euronext.com/en/terms-use
- Euronext delayed data terms: https://www.euronext.com/sites/default/files/stld/terms_and_conditions_for_delayed_data.pdf
- Euronext index data use: https://live.euronext.com/en/products/indices/data-use

Stooq (stooq.com itself could not be read)
- pandas-datareader Stooq reader: https://pandas-datareader.readthedocs.io/en/latest/readers/stooq.html
- QuantStart introduction: https://www.quantstart.com/articles/an-introduction-to-stooq-pricing-data
- Chartoasis guide: https://www.chartoasis.com/free-data-download-stooq-help-cop3/

SEC EDGAR
- APIs: https://www.sec.gov/search-filings/edgar-application-programming-interfaces
- Fair access and User-Agent: https://www.sec.gov/os/accessing-edgar-data

European filings
- filings.xbrl.org: https://filings.xbrl.org/docs/about
- ESMA ESAP: https://www.esma.europa.eu/esmas-activities/data/european-single-access-point-esap
- ESMA press release, ESAP phase 1: https://www.esma.europa.eu/press-news/esma-news/esma-launches-data-collection-under-first-phase-esap
- FCA NSM: https://www.fca.org.uk/markets/primary-markets/regulatory-disclosures/national-storage-mechanism
- NSM terms of use: https://data.fca.org.uk/artefacts/NSM_Terms_of_Use.pdf
- FCA structured annual reports: https://www.fca.org.uk/markets/primary-markets/regulatory-disclosures/esef-filing
- XBRL International on NSM formats: https://www.xbrl.org/news/fca-opens-up-nsm-data-with-viewer-and-new-download-formats/
- FIN-FSA on ESAP and the Finnish OAM: https://www.finanssivalvonta.fi/en/publications-and-press-releases/market-newsletter/market-newletter-32026/esap-phase-1-changes-to-reporting-in-summer-2026/
- Oslo Børs company news archive: https://live.euronext.com/en/markets/oslo/company-news-archive

FX
- Norges Bank exchange rates: https://www.norges-bank.no/en/topics/statistics/exchange_rates/
- Norges Bank exchange rate FAQ: https://www.norges-bank.no/en/topics/statistics/exchange_rates/valutakursar-faq/
- Norges Bank API guide: https://www.norges-bank.no/en/topics/statistics/open-data/guide-data-warehouse/
- Norges Bank CSV format note: https://norges-bank.no/en/topics/Statistics/open-data/News-about-api/2020/2020-09-10-csv-format
- data.norge.no entry (NLOD 2.0): https://data.norge.no/en/datasets/23076ce8-b442-407c-817f-0d4ec3cbe744/api-for-apne-data
- ECB reference rates: https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html
- ECB data API tips: https://data.ecb.europa.eu/help/api/useful-tips
