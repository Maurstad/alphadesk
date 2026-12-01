# Feasibility: a daily universe from free, permitted data (Phase 3A)

Status: **analysis only**, revised 2026-12-01 after a second, deeper licence check and a final quality check. No account
was created, no data downloaded, no API key added and no automated request sent to any data
source. This builds on [`DATA_PROVIDER_EVALUATION.md`](DATA_PROVIDER_EVALUATION.md), and the
written requests it proposes are in [`DATA_PERMISSION_REQUESTS.md`](DATA_PERMISSION_REQUESTS.md).
This is not legal advice.

**Question:** can AlphaDesk run a working daily universe for the US and all of Europe at 0 NOK
(prices, volume, corporate actions, universe and liquidity, fundamentals, FX, calendars) without
breaking any source's terms?

## Answer

**Not today.**

- **US: Conditional – not implementation-ready.** Massive Stocks Basic (prices) and SEC EDGAR
  (fundamentals) cover the US under conditions. **Permanent storage after the free licence ends
  is not permitted** under the Massive terms examined: stored prices and anything that can
  recreate them must be deleted within 30 days. The Phase 2 raw tables are append-only and block
  DELETE, so an approved deletion mechanism is required before any integration. It is not
  designed or implemented in Phase 3A.
- **Europe: no documented legal free access.** No European market has documented free legal
  access for AlphaDesk's automated use today. Several exchanges publish delayed data free of
  charge under MiFIR, but none of the terms read grants free automated retrieval, permanent
  storage, non-display processing and derived datasets to a private person. The status of each
  European market is "Unknown" or "Prohibited" until a written answer arrives.
- **EuroCTP: Blocked at 0 NOK until written clarification (not Permitted).** Display is free for retail investors (Market Data Policy of
  12 June 2026, section 3.1). Non-Display Use requires a paid EuroCTP Data Licence (section 3.2),
  with no waiver for retail investors, so automated use is **Prohibited at 0 NOK as written**.
  Whether MiFIR Article 27h gives retail investors a wider free right is an open question of
  interpretation (request R1).
- **Euronext: Not approved for implementation – permission unresolved.** Delayed data is free to view and to download manually (delayed-data
  terms 2019; no Display Data Fees for delayed display data in the fee schedule effective
  1 October 2026). Euronext says internal, non-commercial use of delayed data does "not usually"
  need a licensing agreement. Under the EMDA effective 1 October 2026, non-display use needs a
  licence and Non-Display Data Fees, and the delayed-data carve-out covers display only.
  Automated retrieval, permanent storage and automated non-display analysis are **Unknown**: no
  document read expressly permits or prohibits them for a private person. Free internal use is not
  treated as permission to automate (request R2).

"Free" means three different things in this document, and they are kept apart (see
[Free to view, download or use in automated analysis](#free-to-view-download-or-use-in-automated-analysis)):
free to **view** on a website, free to **download** files manually, and free to **use in
automated analysis** (scripted retrieval, storage and machine calculation). Only the third is
what AlphaDesk needs.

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
release, The TRADE, **EuroCTP Market Data Policy dated 12 June 2026** (read in full on
2026-12-01), EuroCTP Fee Schedule dated 22 May 2026.

The policy states that it "is subject to review by ESMA and may be subject to change", with 90
days' notice of changes. It refers undefined terms, including "Client", to the EuroCTP Market Data
General Terms and Conditions, which were not found. The MyEuroCTP Terms and Conditions (July 2026)
exist on the EuroCTP CDN but could not be read from this environment.

Documented (Market Data Policy, 12 June 2026; section numbers in brackets):
- D [2] **Non-Display Use**: "The access, processing, or Use of EuroCTP Market Data for purposes
  other than displaying or disseminating such data in a human-readable format."
- D [2] **Non-Professional Client**: a Client or Subscriber who does not meet the definition of a
  Professional Client, "in particular Retail Investors, Academics, Civil Society Organisations or
  Competent Authorities". The definition refers to "MiFIR Article 27(h)1(b)".
- D [2] **Retail Investor**: "a natural person who invests its own money, typically on its own
  behalf and not in an institutional capacity or as a professional investor, solely for Personal
  Investment Activities."
- D [2] **Personal Investment Activities**: "any investment or trading activity undertaken by a
  person for their own benefit", not including trading as a public trader, investment of
  corporate funds or operation of a financial institution.
- D [2] **Real-time EuroCTP Market Data** is data "delivered within the same business day (until
  midnight UTC) as initial publication". The policy does not define delayed data, so same-day data
  with a 15-minute delay is Real-time under this definition.
- D [3.1] "Display Fees shall not apply to Non-Professional Clients, provided the Display Use is
  solely within the scope of their non-professional status." Non-Professional Clients "must
  declare their non-professional status prior to accessing any EuroCTP Market Data."
- D [3.2] "Clients are required to execute a EuroCTP Data Licence prior to engaging in any
  Non-Display Use" of Real-time data or of data provided after midnight (UTC) of the business day
  of publication. "All Non-Display Use is covered by a single monthly EuroCTP Data Licence Fee per
  Client Group."
- D [4.9, 3.4, 3.5] fee waivers exist only for academics, competent authorities and civil-society
  organisations (with prior written approval), for operational use (monitoring, development,
  testing and similar) and for display at business-continuity sites. **No waiver for retail
  investors' non-display use is stated.**
- D [3.3] Clients may not use the data to create Derived Data, but "the creation and use of
  Derived Data will remain allowed strictly for internal purposes."
- D [4.8] Clients may store data after midnight (UTC) "under the terms of their EuroCTP Data
  Licence". End-of-day and historical files are not covered by the Data Licence and are contracted
  separately.
- D: the policy does not mention automated retrieval, scripts or the Web API.
- D (Fee Schedule, 22 May 2026): Non-Professional Clients "are able to access EuroCTP Market Data
  free of charge via the EuroCTP website". The Data Licence for "any Non-Display Use" costs €4,000
  per client group per month, Web API access €56 "per API account", historical daily files €204
  per day.
- D: contact for licensing is sales@euroctp.eu.

Documented (MiFIR as amended by Regulation (EU) 2024/791):
- D, Art. 27h(1)(b): a CTP may "collect fees from users, while providing access, free of charge,
  to the consolidated tape to retail investors", academics, civil-society organisations and
  competent authorities.
- D, Art. 27h(1)(e): the tape must be "easily accessible, machine-readable and usable for all
  users, including retail investors".
- D, recital 28: retail investors should have free access, and the information should be
  "displayed in a user-friendly and human-readable format". Academics and civil-society
  organisations get free access "for research purposes".
- D, recital 26: the CTP may offer a "number of types of licensing for various use cases or
  users". Art. 13(1) and (3): data policies must be public, and fees must be based on cost plus a
  reasonable margin.
- D: Art. 27h contains no wording on display, non-display or non-commercial use. ESMA's Q&A on
  consolidated tapes read here does not address the question.

Interpretation (not legal advice, and not a conclusion):
- I: AlphaDesk's daily job would fetch prices and compute indicators, scores and signals by
  machine. That is "access, processing, or Use ... for purposes other than displaying" the data,
  so it falls within the policy's definition of **Non-Display Use**. AlphaDesk's owner fits the
  policy's definitions of Retail Investor and Non-Professional Client.
- I: under the policy as written, that use requires the paid Data Licence. At 0 NOK it is
  therefore **Prohibited as written**.
- I: **open question, MiFIR Art. 27h.** Two readings are possible. (a) The free retail right in
  Art. 27h(1)(b) covers any use by a retail investor, supported by Art. 27h(1)(e) "machine-readable
  and usable". (b) The free right is met by human-readable access (recital 28), and EuroCTP may
  licence non-display use separately (recital 26), as its policy does. The documents read do not
  settle which reading is right, and AlphaDesk does not decide it. The policy is also still
  "subject to review by ESMA".
- I: whether a single private person can be a "Client" who signs a Data Licence depends on the
  General Terms, which were not found.
- I: the only position AlphaDesk can act on is EuroCTP's own written answer (request R1). A
  regulator's view (ESMA) could be sought if EuroCTP's answer conflicts with Art. 27h.

| Right | Status | Basis |
| --- | --- | --- |
| Automated retrieval | **Prohibited at 0 NOK as written** (Art. 27h question open) | D [2, 3.2]: machine access is Non-Display Use and needs a Data Licence; D: Web API priced; policy silent on scripts |
| Permanent storage | **Unknown** (with a Data Licence: Conditional) | D [4.8]: storage after midnight "under the terms of their EuroCTP Data Licence"; nothing for unlicensed retail users |
| Private application use (incl. non-display) | Display: **Permitted** for retail investors (no Display Fees). Non-display: **Prohibited at 0 NOK as written** (Art. 27h question open) | D [3.1], [3.2]; no retail waiver [4.9] |
| Derived datasets | **Conditional** (internal only; applies to Clients) | D [3.3]: allowed "strictly for internal purposes" |

**Classification: not free for AlphaDesk and not Permitted.** No automated use unless EuroCTP
confirms in writing which provision allows a retail investor's non-display use free of charge.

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
- I: no ML training on Massive data.

**Permanent storage after the free licence ends is not permitted** under the terms examined.
This is documented, not interpreted: "delete it promptly, and in any event within thirty (30)
days", including stored copies and caches.

**Status: Conditional – not implementation-ready.** The Phase 2 raw tables are append-only: the
database blocks UPDATE and DELETE, and corrections are new rows. AlphaDesk therefore cannot
comply with the deletion clause today. Before any Massive integration, the owner must approve a
deletion mechanism, which would need at least:
- a way to remove Massive-sourced raw prices, adjusted series and price-recreating indicators
  within 30 days, through a new, versioned migration (existing migrations stay unchanged);
- a record of what was deleted and when, without keeping the data itself;
- a rule for which scores and signals may be kept (only outputs that cannot recreate prices);
- backups that expire within 90 days.

Nothing of this is designed or implemented in Phase 3A. It belongs to Phase 3B and needs the
owner's approval first.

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

Documents read on 2026-12-01:
- **EMDA General Terms and Conditions and Policies, version 21.0, applicable from 1 October 2026**
  (current). The General Terms and the Internal Use, Redistribution, Service Facilitator,
  MyMarketData and Audit policies were read verbatim. The Definitions section could not be
  extracted from the PDF.
- **Information Product Fee Schedule, version 21.1, applicable from 1 October 2026** (current).
  Read verbatim except the last footnote, where the extracted text ends.
- Terms and Conditions for Delayed Trade Data (© 2019), read in full.
- "Types of Market Data Agreements" page (undated), and the press release on the October 2026
  changes, both read in full.
- For definitions only: EMDA version 11.0 (January 2025), because the October 2026 Definitions
  section could not be read. Definitions quoted from it may have changed.
- Website terms and the MiFID II data page: summary only.

Separate Oslo Børs terms were not found; Oslo is priced in the same fee schedule.

Documented, delayed-data terms (2019):
- D: "The right to Use the Data is free of charge and these Terms do not impose any restrictions
  on the Use", except distribution. "Use" includes "receiving, accessing, downloading, viewing,
  using, distributing and/or otherwise providing access".
- D: the "downloadable Data file is made available on the Euronext website".
- D: the data "may not be copied or further disseminated, by any media whatsoever, except as
  specifically authorized by Euronext". Distribution for a fee or commercial benefit requires an
  agreement.
- D: the terms do not mention automation, scripts, storage or non-display use.

Documented, EMDA effective 1 October 2026 (section numbers in brackets):
- D [Internal Use 10.9]: Euronext "will not be required to report and pay for the Market Data
  Client and its Affiliates Internal Use of Delayed Market Data that is Display Data". This is the
  only carve-out for delayed data, and it covers **display** only.
- D [Internal Use 6.1]: non-display use is "subject to the Market Data Client obtaining the
  appropriate licence for such Use via the Order Form" and paying "the applicable Non-Display Data
  Fees". [Internal Use 10.2]: non-display use "must be licensed separately". No exemption for
  delayed data was found.
- D [Internal Use 1.1, 4.4]: use only "through those means listed in the Order Form"; "an Access ID
  is required for all Use of Information by Users and Devices".
- D [Redistribution 8.1.4, 9.4]: Retail Users receive data through a Market Data Client's approved
  redistribution and "must register ... in the Retail User's name"; Natural User qualification
  for a Retail User "is therefore not available".
- D [General Terms 6.1, 6.2]: rights in the Information remain with Euronext; rights in Original
  Created Works created by the Market Data Client vest in the client.
- D [General Terms 14.3]: a client may continue "using in perpetuity the Information acquired
  during the Term", except after a breach for non-payment. No general retention limit was found.
- D: the readable text does not say whether a natural person can be a Market Data Client, and
  does not mention automated download.
- D (EMDA v11.0 definitions, may have changed): "Other Non-Display Activities" include
  "quantitative analysis" and "portfolio management"; "Information" includes derived data that
  is not an Original Created Work; a Non-Professional Subscriber "subscribes (i.e., registers and
  pays)".
- Correction: an earlier draft cited an "EMDA Use Policy 2.4" saying internal use of delayed data
  is not reportable or fee-liable. The October 2026 EMDA has no such policy; the matching
  provision is Internal Use 10.9, and it is limited to display data.

Documented, Information Product Fee Schedule effective 1 October 2026:
- D: "No Display Data Fees are charged for the Use of Delayed Display Data or Original Created
  Works."
- D: "Non-Display Data Fees apply once per Market Data Client based on the Client Category
  applicable to the Market Data Client, per Information Product."
- D: "Non-Display Trading Activities means the Use of Non-Display Data as part of automated
  calculations or algorithms that result into trading decisions."
- D: the non-display client categories are redistributors, financial institutions, trading
  venues and datafeed recipients. No category for a private natural person was found. Delayed
  non-display fees are shown for redistributors, with a waiver "If a Fee-Liable Circumstance as
  defined in the EMDA does not apply", on application. For the other categories the schedule does
  not say whether delayed non-display is charged.
- Website terms (summary only, not verified verbatim): robots and automated tools are reported as
  "strictly prohibited", and systematic retrieval into databases as prohibited. Whether this
  applies to the delayed-data file service is not stated, so it is not treated as a documented
  prohibition of private automated use.
- D: contact for data licensing is databyeuronext@euronext.com.

Documented ("Types of Market Data Agreements" page, read 2026-12-01; no date or version shown):
- D: "if you only use delayed market data for internal (non-commercial) purposes, a licensing
  agreement with Euronext is not usually required." The wording is "not usually", not "never".
- D: the EMDA is needed to take real-time data from a direct feed or to "further redistribute
  real-time market data and/or delayed market data to a third party". The EDSA covers internal use
  and non-display use of **real-time** data received through a data vendor.
- D: the page does not mention natural persons, automated retrieval, storage or derived data. It
  names "Natural User Application Guidelines" without showing them.

Three questions, kept apart:
- **Free internal use** is documented in the 2019 terms ("free of charge", no restriction on Use),
  and the agreements page says internal, non-commercial use of delayed data does "not usually"
  require a licensing agreement.
- **Automated download** is not documented. The 2019 terms list downloading as a Use but say
  nothing about scripts, and the website terms forbid robots. Free internal use does not by
  itself grant automated retrieval.
- **Automated non-display analysis** is not documented as free. Under the current EMDA (October
  2026), the free carve-out for delayed data covers display only, and non-display use needs a
  licence and Non-Display Data Fees. Whether the EMDA applies to a private person who uses the free
  delayed files under the 2019 terms, without signing an EMDA, is not stated.

| Right | Status | Basis |
| --- | --- | --- |
| Automated retrieval | **Unknown** | D: downloading is a free Use (2019); website terms forbid robots (summary only, not verified verbatim; scope over the file service not stated); scripted use of the file service not addressed |
| Permanent storage | **Unknown** | D: no storage clause; copying restricted "except as specifically authorized" |
| Private application use | Display: **Permitted**. Non-display: **Unknown** (EMDA as written: licence and fees) | D: free Use (2019); D: delayed internal use "not usually" needs an agreement; D: EMDA 2026 Internal Use 6.1, 10.2, 10.9 |
| Derived datasets | Internal: **Unknown**. Distribution: **Prohibited** without authorisation | D: derived data remains Information unless an Original Created Work |

Interpretation:
- I: Euronext's delayed-data terms are the most permissive wording found in Europe, but they were
  written in 2019 and do not address automation or non-display use. The current EMDA (October
  2026) does, and for its licensees it makes non-display use of delayed data licence-bound and
  fee-liable. Which framework governs a private person using the free files must be answered by
  Euronext itself. Until then, non-display use is not treated as free.
- I: one written answer from Euronext would cover Norway and seven other countries (request R2).
- I: delayed files are trade-level and kept about 24 hours, so daily OHLCV would have to be built
  going forward from the first permitted collection day.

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

## Free to view, download or use in automated analysis

"Free" is not one right. This table keeps three meanings apart for the price sources. Only the
last column decides whether AlphaDesk can use a source; it requires all four rights above.

| Source | Free to view | Free to download (manually) | Free to use in automated analysis |
| --- | --- | --- | --- |
| EuroCTP | **Permitted** for retail investors (no Display Fees, policy 3.1) | **Unknown** (end-of-day files contracted separately, policy 4.8) | **Prohibited at 0 NOK as written** (Data Licence before Non-Display Use, policy 3.2; Art. 27h question open) |
| Euronext delayed data | **Permitted** | **Permitted** (files on the website, 2019 terms) | **Unknown** (not approved for implementation – permission unresolved) |
| Nasdaq Nordic delayed data | **Permitted** | **Permitted** (CSV per instrument) | **Prohibited at 0 NOK** (non-display fee-liable) |
| Deutsche Börse delayed data | **Permitted** (view service) | **Conditional** (file service; MDDA for business entities) | **Unknown** |
| LSEG delayed data | **Permitted** ("for information purposes only") | **Conditional** (Users "can use"; files per minute) | **Unknown** |
| SIX closing prices | **Unknown** | **Unknown** (files published; free status not stated) | **Unknown** |
| Massive Stocks Basic (US) | **Conditional** (personal use) | **Conditional** (personal use) | **Conditional – not implementation-ready** (no permanent storage) |
| Yahoo Finance | **Permitted** (website) | **Unknown** | **Prohibited without permission** |
| Stooq | **Permitted** (website) | **Unknown** | **Unknown** |
| EODHD Free (20 calls/day) | **Permitted** | **Permitted** | **Permitted** (too small for a daily universe) |

## Markets that can be supported at 0 NOK today

"Prices" means daily OHLCV and volume for automated scoring. "Supported" requires every needed
right to be Permitted, or Conditional with conditions AlphaDesk can meet.

| Market | Daily prices | Universe and liquidity | Fundamentals | FX | Supported at 0 NOK today? |
| --- | --- | --- | --- | --- | --- |
| **United States** | Massive Stocks Basic: **Conditional** (no permanent storage after licence end; 2 years history) | SEC (Permitted); Massive reference data (Conditional) | SEC EDGAR (Permitted, point in time) | Norges Bank (Permitted) | **Conditional – not implementation-ready**: needs an owner-approved deletion mechanism and owner approval of a free account |
| United Kingdom | LSEG delayed data: **Unknown** | FCA FIRDS/FITRS: **Prohibited** without consent | UKSEF annual reports (Permitted, partial) | Permitted | **No**: legal price access missing |
| Norway | Euronext: **Unknown** (automated use; EMDA: non-display licence) | ESMA FITRS: Unknown (Norway coverage unverified) | ESEF annual (partial) | Permitted | **No** |
| Sweden, Denmark, Finland | Nasdaq Nordic: **Prohibited at 0 NOK** (non-display) | ESMA FITRS: Unknown | ESEF annual (partial) | Permitted | **No** |
| Germany | Deutsche Börse: **Unknown** (MDDA business-only) | ESMA FITRS: Unknown | Weak (missing from filings.xbrl.org) | Permitted | **No** |
| France, Netherlands, Belgium, Portugal, Ireland, Italy, Greece | Euronext: **Unknown** (automated use; EMDA: non-display licence) | ESMA FITRS: Unknown | ESEF annual (partial; Ireland missing) | Permitted | **No** |
| Spain | BME: **not yet checked** | ESMA FITRS: Unknown | ESEF annual (partial) | Permitted | **No** (unknown) |
| Switzerland | SIX closing prices: **Unknown** | Not in FIRDS (outside EU) | No structured free source | Permitted | **No** |
| Other European markets (Austria, Poland and others) | **not yet checked** | ESMA FITRS: Unknown | ESEF annual (partial) | Permitted | **No** (unknown) |
| EU-wide via EuroCTP | **Prohibited at 0 NOK as written** for non-display (Data Licence required, policy 3.2; Art. 27h question open); display free for retail | — | — | — | **No** |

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
   approval for a deletion mechanism for licensed price rows (a new migration; not in Phase 3A),
   and the open points are clarified with Massive (R7): downgrade wording, derived scores, and
   delisted and as-printed coverage on the free plan.
2. **Europe:** written answers to requests R1–R6. The most valuable are:
   - R2 Euronext: eight countries, including Norway.
   - R1 EuroCTP: all EU venues, if EuroCTP confirms a provision that lets a retail investor use
     the data for non-display purposes free of charge.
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
- Market Data Policy (12 June 2026): https://cdn.auth.euroctp.eu/EuroCTP_Market_Data_Policy.pdf
- MyEuroCTP Terms and Conditions (not readable from this environment): https://cdn.auth.euroctp.eu/MyEuroCTP_Terms_and_Conditions.pdf
- MiFIR Art. 27h (ESMA interactive single rulebook) and Regulation (EU) 2024/791, recitals 26, 28 and 33: https://eur-lex.europa.eu/eli/reg/2024/791/oj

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
- Euronext types of market data agreements (read 2026-12-01): https://www.euronext.com/en/data/pricing-specs-agreements/data-agreements-types
- Euronext data agreements (EMDA General Terms and Policies, Fee Schedule): https://www.euronext.com/en/data/market-data/market-data-agreements
- Euronext documentation centre: https://connect2.euronext.com/data/market-data-agreements
- EMDA General Terms and Conditions and Policies (effective 1 October 2026, v21.0): https://connect.euronext.com/sites/default/files/documentation/data/EMDA%20General%20Terms%20and%20Conditions%20and%20Policies%20(effective%201%20October%202026)_0.pdf
- Information Product Fee Schedule (effective 1 October 2026, v21.1): https://connect2.euronext.com/sites/default/files/documentation/data/Information%20Product%20Fee%20Schedule%20%28effective%201%20October%202026%29%20V21.1.pdf
- Euronext press release on agreement changes (1 July and 1 October 2026): https://www.euronext.com/media/15008/download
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
