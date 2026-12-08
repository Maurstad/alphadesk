# Remaining European venues: licence research (Phase 3B, D-037)

Status: **documentation only**, read 2026-12-01. Only public terms pages, policies and price lists
were read. No market-data file, price file or data endpoint was downloaded, no account was created
and no venue was contacted. This is not legal advice.

Method: as in [`FREE_MARKET_DATA_FEASIBILITY.md`](FREE_MARKET_DATA_FEASIBILITY.md). The four rights
are assessed separately, for a private, non-professional person who wants automated daily
end-of-day prices for private analysis:

- **Automated retrieval**
- **Permanent storage**
- **Private application use, including non-display.** Non-display means machine processing such as
  indicators, scores and signals.
- **Derived datasets**

Status values are **Permitted**, **Prohibited** (also "paid", which is prohibited at 0 NOK),
**Conditional** and **Unknown**. "Free to view / download" is kept apart from "free to use in
automated analysis". **Backfill** (one-time history) is kept apart from **daily collection**.

Quotes are short and verbatim from the source. Points taken from a summary of a truncated
document are marked "(summary)".

## Summary

| Venue | Readiness | Free to view / download | Free daily EOD | Free history (backfill) | Automated retrieval | Permanent storage | Non-display analysis | Derived datasets |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| BME (Spain) | **Blocked** at 0 NOK as written | Delayed data, machine-readable, website | Not found | Not found | Unknown | Conditional (licensee terms) | Prohibited at 0 NOK (fee-liable) | Prohibited without written permission |
| Wiener Börse (Austria) | **Blocked** at 0 NOK as written | Not found as a free public file | No (licence fee) | No (on request, priced) | Conditional (feed or SFTP under contract) | Conditional (under contract) | Prohibited at 0 NOK (direct agreement; derived "Other Uses" fee) | Prohibited at 0 NOK (Derived Data Agreement fee) |
| Prague (PSE) | **Conditional** (written permission) | Delayed and official prices on the website | Yes, to view | On request | Conditional ("interference" forbidden; bots not addressed) | Conditional ("own needs") | Unknown (WBAG lists paid non-display) | Unknown (WBAG lists a fee) |
| Budapest (BSE) | **Conditional** (written permission) | Delayed data on the website | Not verified | Yes, to download ("free of charge") | Unknown | Unknown | Unknown | Unknown |
| Zagreb (ZSE) | **Conditional** (written permission) | Delayed, EOD and history on the website "without any fees" | Yes, to view | Yes, to view | Conditional (copying for "personal non-commercial use") | Conditional (personal, non-commercial) | Unknown (WBAG: paid non-display) | Prohibited at 0 NOK as listed by WBAG (derived and non-display fee) |
| Ljubljana (LJSE) | **Conditional** (written permission) | Delayed, EOD and history on the website "free of charge" | Yes, to view | Yes, to view | Unknown (terms of use not read) | Conditional ("may not forward or publish") | Unknown (non-display fees listed for real-time only) | Prohibited at 0 NOK as listed by WBAG (derived and non-display fee) |
| GPW Warsaw (Poland) | **Blocked** for EOD and history (paid) | Delayed data on the website, free | No (paid, PLN 3,600 a year) | No (paid) | Unknown | Prohibited for ordered products without consent | Prohibited at 0 NOK as written (licensed) | Unknown |
| BVB Bucharest (Romania) | **Blocked** without written consent | Delayed data on the website, free | Not found | Not found | Prohibited (automated programs forbidden) | Prohibited without consent | Conditional (strictly personal information only) | Prohibited without consent |
| BSE Sofia (Bulgaria) | **Conditional** (written permission) | Delayed files, machine-readable, no registration | Unknown (an EOD summary exists, price not stated) | Not found | Conditional (machine-readable; no term on automation) | Unknown | Conditional (charges stated only for onward provision) | Conditional (charged when provided to third parties) |
| Luxembourg (LuxSE) | **Conditional** (agreement required; fees not read) | Pre- and post-trade files "free of charge" | Unknown | Unknown | Conditional (non-display agreement) | Unknown | Conditional (Non-Display Information Usage Agreement) | Conditional (agreement) |
| Cyprus (CSE, via ATHEX) | **Insufficient information** | Delayed feed via vendors | Unknown | Unknown | Unknown | Unknown | Conditional (delayed non-display free of exchange fees, for corporate clients after notice) | Unknown |
| Malta (MSE) | **Insufficient information** | Not found | Unknown | Unknown | Unknown | Unknown | Unknown | Unknown |
| Nasdaq Iceland | **Blocked** at 0 NOK as written (provisional) | Delayed CSV files, 24 hours | Not found | Not found | Conditional (APIs are data feeds) | Conditional | Prohibited at 0 NOK (non-display fee-liable) | Conditional |

**No venue is Approved.** None of the terms read grants a private person free automated retrieval,
permanent storage, non-display analysis and derived datasets together. Free history to view or
download exists for Budapest, Zagreb and Ljubljana, and official prices for Prague. That is where a
written backfill answer could matter most.

## Venue details

### BME (Spain)

Read: end-of-day and historical services page; market data transparency obligations; Data
Distribution Agreement (2025 version, read up to clause 9.3); Annex 4 fees (1 July 2025). The 2026
Market Data Licensing Agreement ("effective 23/8/2026, on a voluntary basis, and 1 October 2026,
on a mandatory basis") and the legal notice (refused by robots.txt) could not be read.

- "Delayed Data is made available to the public in a machine readable format free of charge on
  BME website."
- Non-display: "purposes other than its Display Usage". It is fee-liable: the "license fee for
  other non-display usages" is €5,503.29 a year for one device (2025). There is a display-only
  discount for a "Non-Professional Investor". No non-display exemption was found.
- A natural person can sign: the licensee "is a natural and/or legal person who signs the Data
  Distribution Agreement".
- Storage under the agreement: licensees "shall not store, copy, reproduce ... beyond" the licence.
  Derived products need written permission (summary). Redistribution of the data "or any
  derivation" is prohibited.
- EOD and historical products (closing prices, tick data) are offered on request, with no free
  price listed.
- Contacts: infomarketdata@grupobme.es, difusion@grupobme.es.

### Wiener Börse (Austria) and the Wiener Börse data contract

Read: Market Data Agreement v2.00 (applicable 1 October 2026; clauses 1–6 verbatim, the rest as
summary); Annex 1 price list (in full); Derived Data Agreement (in full).

- Non-display: "Accessing, processing or consumption of Real-time Market Data for purposes other
  than Display Data Use". Annex 1: "Non-Display Data Use requires a direct Agreement with WBAG".
  Also: "No Non-Display Fees are collected for Delayed and End-of-Day Market Data", but licence fees
  still apply. For example, Vienna Level 1 is €2,226.20 real-time, €890.48 delayed and €556.55 EOD
  per month.
- Derived Data Agreement: "quantitative analyses" are listed under "Other uses". Vienna "Other
  Uses" costs €861 a month for delayed data.
- Non-professional users "may use Market Data only for their personal use" when supplied by a
  vendor.
- Historical data: "per request", priced.
- Contacts: datafeed@wienerboerse.at; Market Data Sales (wienerboerse.at).

Wiener Börse also sells market data for Prague, Zagreb and Ljubljana. Its price lists show paid
non-display and derived-data use for those venues: Zagreb €300 and Ljubljana €220 per month for
"Derived Data and Non-Display Use", and Prague "Other Uses" €200. This is why non-display analysis
of those venues' data is not treated as free, even where the website data is free to view.

### Prague (PSE)

- The PSE "publishes data from trading with 15 minutes delay", and the official prices on its
  website. "historical data is also available upon request".
- Website terms: "Any interference in the technical or factual character of the Exchange pages is
  forbidden". Use "in way other for users' own needs" is prohibited.
- The Wiener Börse page for Prague says the subscription "covers all types of non-display use until
  further notice". The price list shows Prague non-display fees for real-time data. This conflict
  needs a written answer.

### Budapest (BSE)

- Website data "are delayed by 15 minutes". "A wide range of historical data can be downloaded from
  the BSE website free of charge."
- Delayed and EOD data passed on by vendors reach end users, including private investors, "without
  the conclusion of a subscriber agreement".
- The terms of use and the vendor agreement were not read, so automated retrieval, storage,
  non-display use and derived data are Unknown.

### Zagreb (ZSE)

- "Fifteen minutes delayed data", "End of day data" and "Historical data" are "available to end
  users through Zagreb Stock Exchange web page without any fees".
- Website terms: content is "for personal non-commercial use only". It may not be copied or
  distributed beyond that without express consent.
- Real-time data is "disseminated exclusively via the Vienna Stock Exchange" data feed. Wiener Börse
  lists "Zagreb Derived Data and Non-Display Use" at €300 a month.

### Ljubljana (LJSE)

- Delayed, end-of-day and historical data are available on "The Ljubljana Stock Exchange website
  (free of charge)".
- The fee schedule (effective 1 October 2026) defines a non-professional as "a natural person who
  uses market data exclusively for private purposes". It lists non-display fees for real-time data
  only. Its User definition: "The User may not forward or publish the Data in any way."
- The terms of use and the Market Data Policy 2026 were not read. Contact: datafeed@ljse.si.

### GPW Warsaw (Poland)

Read: WSE Market Data Policy (effective 1 October 2026); Regulations on information services
(2025); price list 2026.

- "Market Data is provided free of charge in the case of Delayed Data", and delayed data is "made
  available via the WSE (GPW) website". Fees for delayed data apply "only where the recipient
  redistributes such data".
- Non-displayed data is defined as "all Market Data that does not fall within the definition" of
  displayed data. Non-display use is subject to licensing.
- EOD is paid: "Daily quotations (WSE data)" costs PLN 3,600 a year (net). Historical data can be
  ordered for a fee.
- Ordered products: the user "is not authorised to copy the Information Products or further
  distribute them in electronic form" (only businesses may).
- Contacts: data.distribution@gpw.pl, historical.data@gpw.pl.

### BVB Bucharest (Romania)

- Delayed (15-minute) trading data is free on the website and in a free account.
- Website terms (Romanian, summarised): automated programs to access or parse the site are
  prohibited ("Este interzisa folosirea de programe automate"). Users may not copy or store the
  content ("copieze, depoziteze") or create derived works without written consent. Retrieving
  electronic data for anything beyond "strictly personal" information needs BVB's written consent.
- Contact: data.information@bvb.ro.

### BSE Sofia (Bulgaria)

- "Bulgarian Stock Exchange provides free access to any customer, including professional". Delayed
  data is "freely accessible (no registration by the user is required) via the website of BSE",
  "in a machine-readable format". Post-trade data is available "until midnight of the business day
  following".
- BSE "will be entitled to charge clients for the use of delayed data" when a client passes it on.
  Value-added services provided to third parties are charged (summary).
- The data-endpoint URLs named in the policy were deliberately not opened. Contacts were not found
  in the documents read.

### Luxembourg (LuxSE)

- "Download our pre- and post-trade data free of charge", with prices "displayed with 15 minutes
  delay".
- "Non-display information usage is defined as access, process or consumption of LuxSE data".
  Non-display use "in real-time, delayed or end-of-day manner" requires a Non-Display Information
  Usage Agreement. The fees were not readable.
- Contact: marketdataservices@luxse.com.

### Cyprus (CSE, data via ATHEX)

- ATHEX: delayed non-display use "is free of exchange fees". Distribution of the delayed feed
  "requires no agreement", but prior written notice is needed. These rules are written for vendors
  and corporate clients, with no route for private persons.

### Malta (MSE)

- The pages read state only "Pre and Post trade information on all securities dealt on its
  market". The website terms of use were not read. No data licence terms were found.

### Nasdaq Iceland

- Nasdaq's MiFID II page: "Use of this data is free", 15-minute delay, "Files are available for 24
  hours". The European Data Policies make non-display "fee-liable regardless of whether" the system
  is local or cloud, including "an individual's desktop".
- Whether these policies cover Nasdaq Iceland is not confirmed in the text read. The status is
  therefore provisional.

## What this changes

- The coverage matrix rows for these venues are updated from "Insufficient information" to the
  readiness above.
- No new permission request is drafted here. If the owner wants written answers, the most useful
  are Zagreb, Ljubljana, Budapest and Prague, which publish free EOD or history on their websites.
  Each would be asked the four-rights and backfill questions. Drafts are prepared only if the owner
  asks, and the owner sends them personally.

## Sources (read 2026-12-01)

- BME: https://www.bolsasymercados.es/en/bme-exchange/prices-and-markets/market-data-services/end-of-day-and-historical-services.html ; https://www.bolsasymercados.es/dam/descargas/servicios-de-datos/market-data-transparency-obligations-en.pdf ; https://www.bolsasymercados.es/dam/descargas/servicios-de-datos/data-distribution-agreement-of-bme-market-data-23-en.pdf ; https://www.bolsasymercados.es/dam/descargas/servicios-de-datos/annex-4-fees-en.pdf
- Wiener Börse: https://www.wienerborse.at/uploads/u/cms/files/market-data/en-market-data-agreement-102026.pdf ; https://www.wienerborse.at/uploads/u/cms/files/market-data/en-annex1-market-data-agreement-102026.pdf ; https://www.wienerborse.at/uploads/u/cms/files/market-data/en-derived-data-agreement-2024.pdf ; https://www.wienerborse.at/en/market-data/market-data-sales/partner-exchanges-products/prague/
- Prague: https://www.pse.cz/en/market-data-dissemination ; https://www.pse.cz/en/legal-information
- Budapest: https://bet.hu/site/Angol/pages/mifid2 ; https://bet.hu/site/Angol/Contents/Vendors/for-investors-and-end-users
- Zagreb: https://zse.hr/en/terms-of-use/1732 ; https://zse.hr/en/end-users/32 ; https://zse.hr/UserDocsImages/docs/marketdata/vendors/ZSE-MIFID-Transparency-Obligation-2026-eng.pdf
- Ljubljana: https://ljse.si/en/market-data-33/32 ; LJSE Market Data Fee Schedule (23 June 2026)
- GPW: https://www.gpw.pl/pub/GPW/files/PDF/dane_rynkowe/WSE_Market_Data_Policy.pdf ; https://www.gpw.pl/pub/GPW/files/PDF/cennik/Regulations_information_services_2025.pdf ; https://www.gpw.pl/pub/GPW/files/PDF/cennik/price_list_2026.pdf
- BVB: https://bvb.ro/TradingAndStatistics/Trading/MiFIDIIData ; https://bvb.ro/Services/DataVending/ForInvestors ; https://bvb.ro/Disclaimer.aspx
- BSE Sofia: https://download.bse-sofia.bg/others/Market_Data_Policy_BSE_ENG.pdf ; https://download.bse-sofia.bg/others/Market%20Data%20Transparency%20Obligation%20Disclosure-ENG.pdf
- LuxSE: https://luxse.com/market-overview/trading-data/pre-and-post-trade-data ; https://luxse.com/market-data-services/ways-to-use-data
- ATHEX (Cyprus): https://athexgroup.gr/non-display-policy ; https://athexgroup.gr/info-services
- Malta: https://borzamalta.com.mt/trading ; https://borzamalta.com.mt/foi
- Nasdaq: https://www.nasdaq.com/solutions/mifid-ii-delayed-data ; https://www.nasdaq.com/docs/data/Nasdaq_European_Data_Policies_September_2026
