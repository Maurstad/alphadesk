# Draft permission requests (Phase 3A)

Status: **drafts only. Nothing has been sent.** The owner decides whether to send each one, and
sends it personally. AlphaDesk never sends messages to data providers. Each request asks for
written confirmation of the four rights defined in
[`FREE_MARKET_DATA_FEASIBILITY.md`](FREE_MARKET_DATA_FEASIBILITY.md). A reply is stored with the
evaluation (summary and date; no personal data in the repository), and the source's status changes
only on a clear written yes.

Placeholders: `[Name]`, `[Country]`. Keep replies and any agreement texts they reference.

## Common text (used in every request except R1 and R2, which have their own full text)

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

Priority (D-033, 2026-12-01): R2 Euronext, R1 EuroCTP, R7 Massive and R8 ESMA. The owner sends
them personally; nothing is sent automatically.

| # | Recipient | Contact (as published) | Replace [DATA] with / add |
| --- | --- | --- | --- |
| R1 (priority) | **EuroCTP** (EU consolidated tape) | sales@euroctp.eu (named in the Market Data Policy, section 8) | Use the specific text in [R1 in full](#r1-euroctp-in-full) instead of the common text. |
| R2 (priority) | **Euronext** (incl. Oslo Børs) | databyeuronext@euronext.com (named in the delayed-data terms and the October 2026 press release) | Use the specific text in [R2 in full](#r2-euronext-in-full) instead of the common text. |
| R3 | **Nasdaq Nordic** | dataeurope@nasdaq.com | "your free MiFID II delayed data (CSV downloads) for Nasdaq Stockholm, Copenhagen and Helsinki". Add: "Your data policies make Non-Display use fee-liable. Is there a waiver for a single private non-professional user's own non-display use?" Backfill (add): "Is historical end-of-day data available that a private person may retrieve and store once, free of charge, and if so, how far back?" |
| R4 | **Deutsche Börse** (Xetra, Börse Frankfurt) | Market Data + Services contact via deutsche-boerse.com/mds (no licensing address found) | "your free delayed data under MiFIR Article 13 (file download service) for Xetra". Add: "The MDDA General Terms state that a Market Data Client may only be a business entity. Which terms govern free delayed data used by a private person?" Backfill (add): "Is historical end-of-day data available that a private person may retrieve and store once, free of charge, and if so, how far back?" |
| R5 | **London Stock Exchange (LSEG)** | marketdata@lseg.com | "your free delayed market data files (LSE post-trade)". Add: "Your terms say Users can use the Delayed Data. Does this include automated download, storage and private non-display processing?" Backfill (add): "Is historical end-of-day data available that a private person may retrieve and store once, free of charge, and if so, how far back?" |
| R6 | **SIX Swiss Exchange** | SIX Financial Information contact form (Sales) | "the daily closing prices and turnover files in your Closing Prices download section". Add: "Are these files free for private use?" Backfill (add): "Is historical end-of-day data available that a private person may retrieve and store once, free of charge, and if so, how far back?" |
| R7 (priority) | **Massive** (US, Stocks Basic) | support@massive.com | Not a permission request but a clarification. Ask: (a) after the free plan ends, must all stored daily bars be deleted, including split-adjusted series computed from them? (b) may scores and signals that cannot recreate prices be kept? (c) does the free plan include delisted tickers and unadjusted (as-printed) daily bars? (d) what does "together with Information you obtained while previously on that plan" mean after a downgrade? |
| R8 (priority) | **ESMA** (FIRDS and FITRS) | ESMA contact form (no data address found) | "FIRDS reference data and FITRS transparency results (average daily turnover, liquidity flag)". Add: "Does the registers legal notice (reproduction authorised with acknowledgement) cover automated download of the published files and private storage?" |
| R9 | **FCA** (FIRDS and FITRS) | FCA re-use request route (fca.org.uk/legal) | "FCA FIRDS and FITRS files from data.fca.org.uk". Add: "Your website terms require prior written consent for automated tools and storage in an electronic retrieval system. May I have that consent for this private use, and does the Open Government Licence apply to these files?" |
| R10 | **Yahoo** (optional) | Not found; via Yahoo's legal/contact pages | "daily prices from Yahoo Finance". Note: the ToS forbid automated collection without "express, prior permission"; only a written yes changes the status. Backfill (add): "Is historical end-of-day data available that a private person may retrieve and store once, free of charge, and if so, how far back?" |
| R11 | **Stooq** (optional) | Not found | "daily price files from stooq.com". Ask for their terms of use as well. Backfill (add): "Is historical end-of-day data available that a private person may retrieve and store once, free of charge, and if so, how far back?" |

The backfill question was added in Phase 3B planning (2026-12-01; decision A-2 in
[`MARKET_DATA_PHASE_3B_DECISIONS.md`](MARKET_DATA_PHASE_3B_DECISIONS.md)).

Not yet researched, so there is no draft: BME (Spain), Wiener Börse (Austria), GPW (Poland) and
the other European venues.

## R1: EuroCTP in full

> **Subject: Free access for one private retail investor: automated daily retrieval, storage and
> own signal calculation**
>
> Hello,
>
> I am a private individual in [Country] investing my own money. I believe I am a Retail Investor
> and a Non-Professional Client as defined in your Market Data Policy (12 June 2026): a natural
> person investing my own money solely for Personal Investment Activities. I am not registered or
> licensed for any financial activity and I provide no services to anyone.
>
> I want to build a personal tool that, once per trading day after the close, retrieves EuroCTP
> post-trade data (daily closing prices and volumes) for EU shares, stores it in a private
> database on my own computer, and calculates technical indicators, scores and buy/sell signals
> for my own manual decisions. Nothing is displayed, shared, sold or passed to anyone else. I place
> all orders myself through my own broker.
>
> I understand that this is Non-Display Use as defined in section 2 of your Market Data Policy.
> Section 3.1 exempts Non-Professional Clients from Display Fees. Section 3.2 requires a EuroCTP
> Data Licence before any Non-Display Use, and I found no waiver for retail investors in sections
> 3.4, 3.5 or 4.9. MiFIR Article 27h(1)(b) requires access free of charge to the consolidated tape
> for retail investors, and Article 27h(1)(e) requires the data to be machine-readable and usable
> for all users, including retail investors.
>
> Could you please confirm in writing:
>
> A. Can I, as one private Retail Investor, carry out this automated Non-Display Use **without
>    payment**? Yes or no.
> B. If yes, which provision allows it (a section of the Market Data Policy, the General Terms and
>    Conditions, the MyEuroCTP Terms, or MiFIR Article 27h), and which channel and request limits
>    apply (website, MyEuroCTP or Web API)?
> C. If yes, may I also, free of charge:
>    1. retrieve the data automatically once per trading day by a script;
>    2. store the retrieved data permanently in a private database on my own systems;
>    3. store the values I calculate from the data (Derived Data, section 3.3) for my own use only?
> D. If no, does EuroCTP consider that the free access for retail investors under MiFIR Article
>    27h(1)(b) is limited to Display Use, and on what basis?
>
> If any of this requires the Data Licence or another fee, please say so. I will then not use the
> data in that way. Please also send, or link to, the General Terms and Conditions and the MyEuroCTP
> Terms and Conditions, and tell me whether a private individual can be a "Client" under them.
>
> Kind regards,
> [Name]

## R2: Euronext in full

> **Subject: Script-based daily download of free delayed post-trade data by a private person**
>
> Hello,
>
> I am a private individual in [Country] investing my own money. I am not registered or licensed
> for any financial activity, I provide no services to anyone, and I have no agreement or
> subscription with Euronext.
>
> I want to use your free delayed post-trade data (the MiFIR file download service) for shares
> listed on Euronext Oslo Børs, Paris, Amsterdam, Brussels, Lisbon, Dublin, Milan and Athens. Your
> Terms and Conditions for Delayed Trade Data say that "The right to Use the Data is free of
> charge" with no restriction on Use other than distribution. Your page "Types of Market Data
> Agreements" says that if delayed market data is used only for internal (non-commercial)
> purposes, a licensing agreement with Euronext "is not usually required". Your EMDA General Terms
> define quantitative analysis as an "Other Non-Display Activity", and your website terms prohibit
> robots and automated tools. I would like to know how these fit together for my case, since free
> internal use does not say whether automated download is allowed.
>
> Could you please answer in writing, with yes or no for each point:
>
> 1. May I download the delayed post-trade files with a small script, once per trading day after
>    the close, at a low request rate you set? If yes, which channel and which limits apply, and
>    does the website ban on automated tools apply to this file service?
> 2. Is my case one where no licensing agreement is required (your "not usually required"), or
>    must I register, apply as a natural user or sign an agreement first? If so, is that free of
>    charge for a private person?
> 3. May I store the downloaded files permanently in a private database on my own computer?
> 4. May I process the data by machine, without displaying it, to calculate my own indicators,
>    scores and buy/sell signals? Is this free under the Delayed Data terms, or is it non-display
>    use that requires a licence or fee under the EMDA and the Information Product Fee Schedule
>    (both effective 1 October 2026)?
> 5. Your EMDA (effective 1 October 2026), Internal Use Policy 10.9, removes the reporting and
>    fee duty only for internal use of Delayed Market Data that is Display Data, and Internal Use
>    6.1 requires a licence and Non-Display Data Fees for non-display use. Do these provisions apply
>    to a private person who uses the free delayed files without an EMDA? If so, is there any
>    licence or waiver that lets one private person use delayed data for non-display purposes free
>    of charge?
> 6. May I store the values I calculate (indicators, scores, signals) for my own use only? Nothing
>    is shown, shared or distributed to anyone.
>
> 7. Is historical end-of-day data for these markets available that a private person may retrieve
>    and store once, free of charge? If so, how far back, and through which channel?
>
> If any of this requires payment, please say so. I will then not use the data in that way. Please
> also send the current Terms and Conditions for Delayed Data, if they have changed since 2019, and
> any terms that apply to Oslo Børs specifically.
>
> Kind regards,
> [Name]

## After replies

- **Clear yes for all four rights:** record the reply's date and wording in the evaluation, move
  the source to Permitted or Conditional, and propose a DECISION_LOG entry for the owner's
  approval.
- **Yes only with payment:** the source stays Prohibited at 0 NOK (D-030).
- **No reply or an unclear reply:** the status stays Unknown, and no automated use follows.
