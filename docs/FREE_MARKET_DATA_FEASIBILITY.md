# Feasibility: a daily universe from free, permitted data (Phase 3A)

Status: **analysis only**, revised 2026-12-01 after a second, deeper licence check. No account
was created, no data downloaded, no API key added and no automated request sent to any data
source. This builds on [`DATA_PROVIDER_EVALUATION.md`](DATA_PROVIDER_EVALUATION.md), and the
written requests it proposes are in [`DATA_PERMISSION_REQUESTS.md`](DATA_PERMISSION_REQUESTS.md).
This is not legal advice.

**Question:** can AlphaDesk run a working daily universe for the US and all of Europe at 0 NOK
(prices, volume, corporate actions, universe and liquidity, fundamentals, FX, calendars) without
breaking any source's terms?

## Answer

**Not today.**

- **US: Conditional.** The US can be supported with conditions: Massive Stocks Basic for prices
  and SEC EDGAR for fundamentals. The conditions are that stored prices must be deleted if the
  free licence ends, and the data must stay personal and non-professional.
- **Europe: no documented legal free access.** No European market has documented free legal
  access for AlphaDesk's automated use today. Several exchanges publish delayed data free of
  charge under MiFIR, but none of the terms read grants free automated retrieval, permanent
  storage, non-display processing and derived datasets to a private person. The status of each
  European market is "Unknown" or "Prohibited" until a written answer arrives.
- **EuroCTP: not classified as free for AlphaDesk.** The EU consolidated tape launched on
  14 September 2026. It is free for retail investors only as display on the EuroCTP website.
  Non-display use requires a paid data licence, and the Market Data Policy and General Terms are
  not publicly readable.

The universe stays the US and all of Europe (D-030). Markets without legal access are reported as
uncovered, not removed.

## Method and status vocabulary

The four rights are assessed separately for every source:

1. **Automated retrieval**: software fetches the data without a person clicking.
2. **Permanent storage**: AlphaDesk keeps the data indefinitely, including after any account ends.
3. **Private application use**: use in a private, non-professional tool for the owner's own
   investments. This includes **non-display use**, meaning machine processing such as indicator,
   score and signal calculation without showing the data on screen.
4. **Derived datasets**: storing values computed from the data, such as adjusted prices,
   indicators, scores and signals.

| Status | Meaning |
| --- | --- |
| **Permitted** | The source's own terms allow it, quoted |
| **Prohibited** | The terms forbid it, or allow it only against payment (equivalent to prohibited at 0 NOK) |
| **Conditional** | The terms allow it only under stated conditions, quoted |
| **Unknown** | The terms read do not address it, or the governing document could not be read |

In the tables, **D** marks documented terms (quotes from the source) and **I** marks AlphaDesk's
own interpretation. A source is usable for automated operation only if all four rights are
Permitted, or Conditional with conditions AlphaDesk can meet.

## Source-by-source results

### EuroCTP (EU consolidated tape for shares and ETFs)

Launch: authorised by ESMA on 27 July 2026, with a transition period to 30 September 2026. Go-live
on **14 September 2026** (reported by trade press; the owner confirms it). Sources: ESMA press
release, The TRADE, EuroCTP Fee Schedule dated 22 May 2026. The **Market Data Policy (May 2026)
and General Terms and Conditions** are named in the fee schedule but were not publicly reachable.
The EuroCTP website renders only with JavaScript and could not be read from this environment.

Documented (Fee Schedule):
- D: "Non-Professional Clients ... are able to access EuroCTP Market Data free of charge via the
  EuroCTP website." Non-Professional Clients are "Retail Investors, Competent Authorities, Civil
  Society Organisations and Academics".
- D: the Data Licence gives "the right to access EuroCTP Market Data for any Non-Display Use" at
  €4,000 per client group per month. Web API access costs €56 "per API account". End-of-day files
  come only with the Data Licence, and historical daily files cost €204 per day.
- D: no exemption from non-display fees for private or non-professional users is stated. Fee
  waivers are mentioned only for redistribution to academics, authorities and civil-society
  organisations, "subject to prior written approval".
- D: the terms "Display Use" and "Non-Display Use" are not defined in the fee schedule; they refer
  to "the Agreement", which was not readable.

Interpretation:
- I: AlphaDesk's daily job would fetch prices and compute indicators, scores and signals by
  machine, without a person viewing the data. Under the industry meaning of the term (for example
  Nasdaq: non-display is access "by a machine"), this is **Non-Display Use**. The only free
  channel documented is website display, so AlphaDesk's use is not documented as free.
- I: a private non-professional investor may be able to get a written waiver. Nothing documented
  suggests one exists, so it must be asked (request R1).

| Right | Status | Basis |
| --- | --- | --- |
| Automated retrieval | **Prohibited at 0 NOK** | D: API access and non-display use are priced; free access is "via the EuroCTP website" |
| Permanent storage | **Unknown** | Policy and terms not readable |
| Private application use (incl. non-display) | **Prohibited at 0 NOK** (display only: Conditional) | D: non-display requires the paid Data Licence; free display for Non-Professional Clients |
| Derived datasets | **Unknown** | Not addressed in the fee schedule |

**Classification: not free for AlphaDesk.** It stays that way until EuroCTP confirms in writing
that free access covers this use.

### Massive (formerly Polygon.io) Stocks Basic, US

Sources: Market Data Terms (last updated 3 November 2026), Individuals Terms of Service (24
November 2026), stocks page, professional-status FAQ. Free plan: $0, "no credit card", 5 requests
per minute, end of day, 2 years of history, reference data, corporate actions, technical
indicators. Bars are split-adjusted by default; "pass false for as-printed".

Documented:
- D: licence "solely for your own personal, non-business and non-commercial use". "Personal use
  includes your own research, analysis and investment activities". The terms apply to "free and
  paid individual plans" and to "free access".
- D: Non-Professional status is a self-declaration and must stay true. A financial activity that
  needs registration or licensing is excluded. The account must be in the user's own name.
- D: access methods include "REST APIs, WebSockets, flat files and downloads". Users "may use
  supported interfaces to build and run your own personal applications and analyses". It is
  prohibited to "Circumvent rate limits, usage quotas, payment requirements or other technical
  limits". Massive may "set, enforce, and change rate limits ... at any time".
- D: the licence covers "access, download, store and use" of the Information. When the licence
  ends, "you must stop using it and delete it promptly, and in any event within thirty (30) days",
  including "downloaded files, stored copies and caches". Unused automatic backups may be kept up
  to 90 days. Users may keep "your own analyses, code and other results that do not contain the
  Information and cannot reasonably be used to recreate it or as a substitute for it".
- D: data "derived from" the Information that "can identify, recalculate, reverse engineer ... or
  can create a substitute" remains Information. Derived datasets, indices, benchmarks and reference
  prices need a separate licence. Training AI/ML models on the data is prohibited without express
  permission.
- D: Massive may terminate "for any reason on thirty (30) days' notice" and may change or disable
  access "at any time ... without notice". Revisions may be made without notice.
- D: after a downgrade, the licence covers the new plan's Information "together with Information
  you obtained while previously on that plan". This wording is ambiguous and needs clarification
  (request R7).

| Right | Status | Basis |
| --- | --- | --- |
| Automated retrieval | **Conditional** | D: API access for personal applications; within rate limits, no circumvention |
| Permanent storage | **Conditional** (not permanent) | D: storage only while licensed; delete within 30 days after the licence ends (backups up to 90 days) |
| Private application use (incl. non-display) | **Permitted** | D: own research, analysis and investment activities; non-professional, no sharing |
| Derived datasets | **Conditional** | D: only results that cannot recreate or substitute the prices may be kept after the licence ends |

Interpretation:
- I: AlphaDesk as a private analysis tool for the owner's own investments is within the terms,
  provided the owner stays non-professional, nothing is shown to others and rate limits are
  respected.
- I: stored raw prices, adjusted prices and price-like indicators (for example moving averages)
  can recreate prices. They must be deleted within 30 days if the licence ends.
- I: scores and signals that cannot recreate prices may be kept, but this is a judgement per
  output.
- I: **conflict with the Phase 2 design.** Raw tables are append-only, and the database blocks
  DELETE. Using Massive therefore needs a documented, approved purge procedure for Massive-sourced
  rows (a future migration, not in this phase). Without one, AlphaDesk could not comply with the
  deletion clause.
- I: no ML training on Massive data.

### Deutsche Börse (Xetra, Börse Frankfurt)

Documented:
- D (delayed-data page): "free-of-charge access to delayed pre-trade and post-trade Market Data"
  under MiFIR Art. 13. The data has a 15-minute delay, is provided per minute through a view
  service and a file download service, and is available "until midnight of the following business
  day".
- D (Market Data Policy FAQ v3.0): "The access to and use of the Delayed Data is subject to a
  license". Free use is "only granted if the User ... does not commercialize the Delayed Data".
- D (MDDA General Terms v10.1, effective 1 August 2026): "Market Data Client may only be a business
  entity". "data derived from Information is still deemed to be Information". "Usages not
  explicitly covered ... are not licensed". Non-Display Data Usage is defined for **Real-time**
  Data, meaning a delay under 15 minutes.
- D: no private-user exemption and no clause on storing delayed data were found.

Interpretation:
- I: it is unclear whether the MDDA (business entities only) governs free delayed data used by a
  private person. If it does, a private person cannot be a licensee.
- I: delayed data is per trade or per minute, available only for about one day, so daily OHLCV
  would have to be built from it going forward.

| Right | Status | Basis |
| --- | --- | --- |
| Automated retrieval | **Unknown** | A file download service exists; no clause found on automated use by private persons |
| Permanent storage | **Unknown** | No storage clause for delayed data |
| Private application use | **Unknown** (MDDA as written: Prohibited for private persons) | D: business entities only; D: free if not commercialised |
| Derived datasets | **Conditional** | D: derived data is Information and needs a licence |

### Euronext (Oslo, Paris, Amsterdam, Brussels, Lisbon, Dublin, Milan, Athens)

Documented:
- D (delayed-data terms, 2019): Euronext must provide delayed data "free of charge, 15 minutes after
  initial publication". "The right to Use the Data is free of charge and these Terms do not impose
  any restrictions on the Use". The data "may not be further distributed" without a licence.
- D (MiFID II data page, partly summary): delayed **post-trade** data as CSV files generated on
  request via the file download service. Files are kept at least 24 hours, and a per-user
  application process applies to natural persons. End-of-day and historical data are not described
  as free. Agreements are on a client portal that was not read.
- D (website terms, summary only): robots and automated tools are "strictly prohibited";
  systematic retrieval into databases is prohibited.

| Right | Status | Basis |
| --- | --- | --- |
| Automated retrieval | **Unknown** (website: Prohibited) | Website terms forbid robots; whether the file download service may be scripted is not stated |
| Permanent storage | **Conditional** | D: no restrictions on Use, but no further distribution; 2019 terms, current agreements not read |
| Private application use | **Conditional** | D: Use is free and unrestricted, but the registration conditions for natural persons were not read |
| Derived datasets | **Conditional** | D: no restriction on Use; distribution needs a licence |

Interpretation:
- I: Euronext's delayed-data terms are the most permissive found in Europe. The blocker is the
  channel: there is no documented permission to automate the download.
- I: one written answer from Euronext would cover Norway and seven other countries (request R2).

### Nasdaq Nordic (Stockholm, Copenhagen, Helsinki, Baltics)

Documented:
- D (MiFID II delayed data page): delayed data "is available to view on screen as well as" in
  downloadable CSV files per instrument, for the current trading day, kept for 24 hours. "Use of
  this data is free"; fees may apply if it is sold as part of a commercial solution. Contact:
  dataeurope@nasdaq.com.
- D (European Data Policies): "Non-Display is fee-liable regardless of whether" it runs in the
  cloud, locally or in an enterprise. Non-Display is defined as automated access "by a machine".
  Single-security derived data is generally fee-liable. VWAP and signal creation are listed as not
  fee-liable.

| Right | Status | Basis |
| --- | --- | --- |
| Automated retrieval | **Prohibited at 0 NOK** | D: machine access is Non-Display, which is fee-liable |
| Permanent storage | **Unknown** | Not addressed |
| Private application use (incl. non-display) | **Prohibited at 0 NOK** (viewing and manual CSV: Permitted) | D: "Use of this data is free" for viewing; non-display is fee-liable |
| Derived datasets | **Conditional** | D: single-security derived data fee-liable; signal creation not fee-liable |

Interpretation:
- I: only a written non-display waiver for one private non-professional user would change this
  (request R3).

### London Stock Exchange (LSEG)

Documented:
- D: LSEG "makes pre-trade and post-trade data available 15 minutes after its initial
  publication" as per-minute files. It covers LSE and Turquoise pre-trade, and LSE and TRADEcho
  post-trade. No end-of-day or historical file is listed.
- D: "Natural or legal persons ("Users") can use the Delayed Data". The data is "for information
  purposes only".
- D: use "in added value services where a charge is applied" and charged onward distribution need
  a licence. Contact: marketdata@lseg.com.

| Right | Status | Basis |
| --- | --- | --- |
| Automated retrieval | **Unknown** | Not addressed |
| Permanent storage | **Unknown** | Not addressed |
| Private application use | **Conditional** (non-display: Unknown) | D: Users "can use" the Delayed Data |
| Derived datasets | **Conditional** | D: a licence is needed only for charged value-added services |

Interpretation:
- I: the terms read do not forbid AlphaDesk's private, uncharged use, but they do not grant
  automation or storage either (request R5).

### SIX Swiss Exchange

Documented (partly summary):
- D: daily closing prices and on-order-book turnover are published as downloadable files. The
  first version comes at 17:45 CET, with hourly updates until 23:45.
- D: whether the files are free is not stated. "Further distribution and use by third parties
  prohibited" (market data disclaimer; its scope over these files is not confirmed).
- D: MiFIR does not apply in Switzerland.

| Right | Status | Basis |
| --- | --- | --- |
| Automated retrieval | **Unknown** | Not addressed |
| Permanent storage | **Unknown** | Not addressed |
| Private application use | **Unknown** | Not addressed |
| Derived datasets | **Unknown** | Not addressed (redistribution prohibited) |

Interpretation:
- I: closing-price files are exactly the data AlphaDesk needs for Switzerland, and the only open
  question is permission (request R6).

### ESMA FIRDS and FITRS (EU universe and liquidity)

Documented:
- D: FITRS gives per share "The average daily turnover", "The average daily number of
  transactions", a liquidity flag and "The most relevant market". Full files are weekly and delta
  files daily. ISIN-level records older than 18 months are removed from the full files.
- D: a documented machine route exists: "To support automated download of the files, it is
  possible to list the files published".
- D (ESMA registers legal notice): "Reproduction of all information on this site (REGISTERS
  information) is authorised except as otherwise stated", subject to acknowledging the source. If
  the information "is transformed by the user", this must be "stated explicitly" when republished.

| Right | Status | Basis |
| --- | --- | --- |
| Automated retrieval | **Unknown** (I: likely acceptable) | D: automated listing of files is described technically, but not as a licence |
| Permanent storage | **Unknown** (I: likely covered by "reproduction ... authorised") | D: reproduction authorised with acknowledgement |
| Private application use | **Unknown** (I: likely acceptable) | Not addressed |
| Derived datasets | **Conditional** | D: transformed data must be flagged if republished |

Interpretation:
- I: the most favourable source found for the European universe. Asking for a short confirmation
  is still recommended (request R8).

### FCA FIRDS and FITRS (UK universe and liquidity)

Documented:
- D (FCA website terms): use of any "scraper," "robot," "bot," "spider," "data mining" or similar
  tool is not allowed "without the prior written consent of the FCA".
- D: content may not be included in "any public or private electronic retrieval system" without
  written permission. Any re-use beyond the copyright notice "is prohibited" without prior written
  permission.
- D: the Open Government Licence applies only where "expressly stated". No such statement was found
  for FIRDS or FITRS. The data portal API is documented as "rate limited".

| Right | Status | Basis |
| --- | --- | --- |
| Automated retrieval | **Prohibited** without written consent (API scope: Unknown) | D: bots require prior written consent |
| Permanent storage | **Prohibited** without written permission | D: no private electronic retrieval system |
| Private application use | **Conditional** | D: personal copies for personal viewing |
| Derived datasets | **Prohibited** without written permission | D: re-use prohibited unless explicitly permitted |

Interpretation:
- I: written consent from the FCA is needed before automated use (request R9).

### Sources assessed earlier (unchanged; see evaluation)

| Source | Automated retrieval | Permanent storage | Private application use | Derived datasets |
| --- | --- | --- | --- | --- |
| SEC EDGAR (US fundamentals) | Permitted (≤ 10 req/s, User-Agent) | Permitted | Permitted | Permitted |
| Norges Bank (FX) | Permitted | Permitted (NLOD 2.0) | Permitted | Permitted |
| filings.xbrl.org (EU/UK annual reports) | Permitted | Permitted | Permitted | Permitted ("no restrictions") |
| EODHD Free (20 calls/day, 1 year) | Permitted | Permitted (private, non-commercial) | Permitted | Permitted (own use) |
| Yahoo / yfinance | Prohibited without permission | Unknown | Unknown | Unknown |
| Stooq | Unknown | Unknown | Unknown | Unknown |
| Tiingo Starter | Conditional | Prohibited | Permitted (internal) | Prohibited (persistent) |
| Alpha Vantage free | Unknown | Unknown | Permitted (personal) | Unknown |
| Twelve Data Basic | Conditional | Unknown | Permitted (personal) | Conditional |

## Markets that can be supported at 0 NOK today

"Prices" means daily OHLCV and volume for automated scoring. "Supported" requires every needed
right to be Permitted, or Conditional with conditions AlphaDesk can meet.

| Market | Daily prices | Universe and liquidity | Fundamentals | FX | Supported at 0 NOK today? |
| --- | --- | --- | --- | --- | --- |
| **United States** | Massive Stocks Basic: **Conditional** (delete on licence end; 2 years history) | SEC (Permitted); Massive reference data (Conditional) | SEC EDGAR (Permitted, point in time) | Norges Bank (Permitted) | **Yes, conditionally**: needs an approved purge procedure and owner approval of a free account |
| United Kingdom | LSEG delayed data: **Unknown** | FCA FIRDS/FITRS: **Prohibited** without consent | UKSEF annual reports (Permitted, partial) | Permitted | **No**: legal price access missing |
| Norway | Euronext: **Unknown** (channel) | ESMA FITRS: Unknown (Norway coverage unverified) | ESEF annual (partial) | Permitted | **No** |
| Sweden, Denmark, Finland | Nasdaq Nordic: **Prohibited at 0 NOK** (non-display) | ESMA FITRS: Unknown | ESEF annual (partial) | Permitted | **No** |
| Germany | Deutsche Börse: **Unknown** (MDDA business-only) | ESMA FITRS: Unknown | Weak (missing from filings.xbrl.org) | Permitted | **No** |
| France, Netherlands, Belgium, Portugal, Ireland, Italy, Greece | Euronext: **Unknown** (channel) | ESMA FITRS: Unknown | ESEF annual (partial; Ireland missing) | Permitted | **No** |
| Spain | BME: **not yet checked** | ESMA FITRS: Unknown | ESEF annual (partial) | Permitted | **No** (unknown) |
| Switzerland | SIX closing prices: **Unknown** | Not in FIRDS (outside EU) | No structured free source | Permitted | **No** |
| Other European markets (Austria, Poland and others) | **not yet checked** | ESMA FITRS: Unknown | ESEF annual (partial) | Permitted | **No** (unknown) |
| EU-wide via EuroCTP | **Prohibited at 0 NOK** for non-display; free only as website display | — | — | — | **No** |

### Markets still lacking legal data access

All European markets lack it today:
- United Kingdom
- Norway
- Sweden, Denmark and Finland
- Germany
- France, Netherlands, Belgium, Portugal, Ireland, Italy and Greece
- Spain
- Switzerland
- the remaining European markets

The missing piece is the same everywhere: written permission for automated, private,
non-commercial use of delayed or end-of-day prices, including storage and derived data. The
universe is not reduced. These markets are shown as "No data" until access is documented.

## What it would take

1. **US:** the owner approves a free Massive account in Phase 3B, AlphaDesk designs and gets
   approval for a purge procedure for licensed price rows, and three open points are clarified
   with Massive: downgrade wording, derived scores, and delisted coverage on the free plan.
2. **Europe:** written answers to requests R1–R6. The most valuable are:
   - R2 Euronext: eight countries, including Norway.
   - R1 EuroCTP: all EU venues, if a non-display waiver exists for private investors.
   - R3 Nasdaq Nordic: three countries.
3. **Universe and liquidity:** confirmations from ESMA (R8) and the FCA (R9).
4. **European history:** even with permission, delayed data starts from the day collection
   begins. Twelve-month momentum and trend scores need about 12 months of collection. Volume and
   risk scores need about 3–6 months.
5. **Manual downloads** stay limited to verification samples. A daily manual download for a
   European mid/large-cap universe is not realistic.

## Sources (read 2026-12-01)

EuroCTP
- Fee schedule (22 May 2026): https://cdn.auth.euroctp.eu/EuroCTP_Fee_Schedule.pdf
- ESMA press release: https://www.esma.europa.eu/sites/default/files/2026-07/ESMA71-545613100-2975%5FESMA%5Fauthorises%5FEuroCTP%5Fas%5Fthe%5FConsolidated%5FTape%5FProvider%5Ffor%5Fshares%5Fand%5Fexchange-traded%5Ffunds%5F-%5FPress%5Frelease.pdf
- The TRADE: https://www.thetradenews.com/euroctp-secures-esma-authorisation-to-operate-eu-shares-and-etfs-consolidated-tape/
- ESMA on consolidated tapes: https://www.esma.europa.eu/press-news/esma-news/esma-clarifies-expectations-run-launch-eus-consolidated-tapes

Massive
- Market Data Terms: https://massive.com/legal/market-data-terms-of-service
- Individuals Terms of Service: https://massive.com/individuals-terms-of-service
- Stocks page (free plan): https://massive.com/stocks
- Professional status: https://massive.com/blog/understanding-professional-status

Exchanges
- Deutsche Börse delayed data: https://mds.deutsche-boerse.com/mds-en/real-time-data/Delayed-data
- Deutsche Börse policy FAQ v3.0: https://www.mds.deutsche-boerse.com/resource/blob/5322802/8a82ea41893249520d1b5fb4878c8dad/data/Market%20Data%20Policy%20Guidelines%20and%20FAQ_V3_0.pdf
- Deutsche Börse MDDA GTC v10.1: https://mds.deutsche-boerse.com/resource/blob/5353324/7f5b78cb801aa717f72d58cac8725956/data/MDDA_GTC_10_1.pdf
- Euronext delayed data terms: https://www.euronext.com/sites/default/files/stld/terms_and_conditions_for_delayed_data.pdf
- Euronext MiFID II data: https://www.euronext.com/en/data/market-data/mifid-ii-compliant-data
- Euronext terms of use: https://euronext.com/en/terms-use
- Nasdaq MiFID II delayed data: https://www.nasdaq.com/solutions/mifid-ii-delayed-data
- Nasdaq European Data Policies: https://www.nasdaq.com/docs/data/Nasdaq_European_Data_Policies_September_2026
- LSEG delayed data terms: https://dmd.lseg.com/delayed-market-data/terms-and-conditions.htm
- LSEG delayed data documents: https://dmd.lseg.com/dmd/delayed-market-data-documents.html
- SIX historical prices: https://www.six-group.com/en/market-data/statistics/historical-prices.html
- SIX market data disclaimer: https://www.six-group.com/en/services/legal/terms-and-conditions/market-data-disclaimer.html

Registers
- ESMA registers legal notice: https://registers.esma.europa.eu/publication/legalNoticePage
- ESMA FITRS download instructions: https://www.esma.europa.eu/sites/default/files/2023-12/ESMA65-8-5240_FIRDS_Transparency_Download_Instructions.pdf
- ESMA MiFIR reporting: https://www.esma.europa.eu/data-reporting/mifir-reporting
- FCA legal terms: https://www.fca.org.uk/legal
- FCA FIRDS and FITRS specifications: https://www.fca.org.uk/publication/systems-information/fca-firds-tech-spec.pdf , https://www.fca.org.uk/publication/systems-information/fca-fitrs-tech-spec.pdf

Earlier sources: see [`DATA_PROVIDER_EVALUATION.md`](DATA_PROVIDER_EVALUATION.md#sources).
