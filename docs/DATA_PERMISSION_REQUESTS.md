# Draft permission requests (Phase 3A)

Status: **drafts only. Nothing has been sent.** The owner decides whether to send each one, and
sends it personally. AlphaDesk never sends messages to data providers. Each request asks for
written confirmation of the four rights defined in
[`FREE_MARKET_DATA_FEASIBILITY.md`](FREE_MARKET_DATA_FEASIBILITY.md). A reply is stored with the
evaluation (summary and date; no personal data in the repository), and the source's status changes
only on a clear written yes.

Placeholders: `[Name]`, `[Country]`. Keep replies and any agreement texts they reference.

## Common text (used in every request)

> **Subject: Permission request: private, non-commercial use of delayed / end-of-day market data**
>
> Hello,
>
> I am a private individual in [Country] investing my own money. I am not a professional user,
> I am not registered or licensed for any financial activity, and I do not provide services to
> anyone else. I am building a personal analysis tool that runs once per trading day after the
> close. It would use [DATA] for the instruments listed on your venue(s). The results (technical
> indicators, scores and buy/sell signals for my own manual decisions) are only for me. Nothing is
> shown, shared, sold or redistributed to any other person. I place all orders manually through my
> own broker.
>
> I would like to stay fully within your terms and at no cost. Could you please confirm in writing
> whether the following is permitted free of charge for a private non-professional user, and if
> so, under which conditions?
>
> 1. **Automated retrieval**: a small script downloading the data once per day (a low number of
>    requests, within any limits you set).
> 2. **Permanent storage**: keeping the downloaded data in a private database on my own systems.
> 3. **Private application use, including non-display use**: processing the data by machine in my
>    own software, without displaying it, to calculate indicators, scores and signals.
> 4. **Derived data**: storing values calculated from the data (adjusted prices, indicators,
>    scores) for my own use only.
>
> If any of this requires a paid licence, please tell me. I will then not use the data in this
> way. If a different free channel or document applies (for example a specific licence for
> non-professional users), I would be grateful for a link.
>
> Kind regards,
> [Name]

## Recipient-specific requests

| # | Recipient | Contact (as published) | Replace [DATA] with / add |
| --- | --- | --- | --- |
| R1 | **EuroCTP** (EU consolidated tape) | Contact page on euroctp.eu (no address found; registered office Herengracht 208, Amsterdam) | "EuroCTP post-trade data, ideally end-of-day files or daily closing prices and volumes, for EU shares". Add: "Your fee schedule states that Non-Professional Clients may access data free of charge via the EuroCTP website, and that Non-Display Use requires a Data Licence. Is there a free arrangement for a private retail investor's own non-display use? Please also send the Market Data Policy (May 2026) and General Terms." |
| R2 | **Euronext** (incl. Oslo Børs) | euronext.com contact form, topic "Data" | "your free delayed post-trade data under MiFIR Article 13 (file download service), for Oslo, Paris, Amsterdam, Brussels, Lisbon, Dublin, Milan and Athens". Add: "Your Terms and Conditions for Delayed Data say the right to Use is free with no restrictions on Use other than distribution. May a private user retrieve these files by script, given that the website terms prohibit automated tools?" |
| R3 | **Nasdaq Nordic** | dataeurope@nasdaq.com | "your free MiFID II delayed data (CSV downloads) for Nasdaq Stockholm, Copenhagen and Helsinki". Add: "Your data policies make Non-Display use fee-liable. Is there a waiver for a single private non-professional user's own non-display use?" |
| R4 | **Deutsche Börse** (Xetra, Börse Frankfurt) | Market Data + Services contact via deutsche-boerse.com/mds (no licensing address found) | "your free delayed data under MiFIR Article 13 (file download service) for Xetra". Add: "The MDDA General Terms state that a Market Data Client may only be a business entity. Which terms govern free delayed data used by a private person?" |
| R5 | **London Stock Exchange (LSEG)** | marketdata@lseg.com | "your free delayed market data files (LSE post-trade)". Add: "Your terms say Users can use the Delayed Data. Does this include automated download, storage and private non-display processing?" |
| R6 | **SIX Swiss Exchange** | SIX Financial Information contact form (Sales) | "the daily closing prices and turnover files in your Closing Prices download section". Add: "Are these files free for private use?" |
| R7 | **Massive** (US, Stocks Basic) | support@massive.com | Not a permission request but a clarification. Ask: (a) after the free plan ends, must all stored daily bars be deleted, including split-adjusted series computed from them? (b) may scores and signals that cannot recreate prices be kept? (c) does the free plan include delisted tickers and unadjusted (as-printed) daily bars? (d) what does "together with Information you obtained while previously on that plan" mean after a downgrade? |
| R8 | **ESMA** (FIRDS and FITRS) | ESMA contact form (no data address found) | "FIRDS reference data and FITRS transparency results (average daily turnover, liquidity flag)". Add: "Does the registers legal notice (reproduction authorised with acknowledgement) cover automated download of the published files and private storage?" |
| R9 | **FCA** (FIRDS and FITRS) | FCA re-use request route (fca.org.uk/legal) | "FCA FIRDS and FITRS files from data.fca.org.uk". Add: "Your website terms require prior written consent for automated tools and storage in an electronic retrieval system. May I have that consent for this private use, and does the Open Government Licence apply to these files?" |
| R10 | **Yahoo** (optional) | Not found; via Yahoo's legal/contact pages | "daily prices from Yahoo Finance". Note: the ToS forbid automated collection without "express, prior permission"; only a written yes changes the status. |
| R11 | **Stooq** (optional) | Not found | "daily price files from stooq.com". Ask for their terms of use as well. |

Not yet researched, so there is no draft: BME (Spain), Wiener Börse (Austria), GPW (Poland) and
the other European venues.

## After replies

- **Clear yes for all four rights:** record the reply's date and wording in the evaluation, move
  the source to Permitted or Conditional, and propose a DECISION_LOG entry for the owner's
  approval.
- **Yes only with payment:** the source stays Prohibited at 0 NOK (D-030).
- **No reply or an unclear reply:** the status stays Unknown, and no automated use follows.
