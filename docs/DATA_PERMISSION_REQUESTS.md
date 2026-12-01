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

| # | Recipient | Contact (as published) | Replace [DATA] with / add |
| --- | --- | --- | --- |
| R1 | **EuroCTP** (EU consolidated tape) | Contact page on euroctp.eu (no address found; registered office Herengracht 208, Amsterdam) | Use the specific text in [R1 in full](#r1-euroctp-in-full) instead of the common text. |
| R2 | **Euronext** (incl. Oslo Børs) | databyeuronext@euronext.com (named in the delayed-data terms and the October 2026 press release) | Use the specific text in [R2 in full](#r2-euronext-in-full) instead of the common text. |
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

## R1: EuroCTP in full

> **Subject: Free access for one private retail investor: automated daily retrieval, storage and
> own signal calculation**
>
> Hello,
>
> I am a private individual in [Country] investing my own money. I am a retail investor and a
> Non-Professional Client in the sense of your Fee Schedule (22 May 2026). I am not registered or
> licensed for any financial activity and I provide no services to anyone.
>
> I want to build a personal tool that, once per trading day after the close, retrieves EuroCTP
> post-trade data (daily closing prices and volumes, or end-of-day files) for EU shares, stores it
> in a private database on my own computer, and calculates technical indicators, scores and
> buy/sell signals for my own manual decisions. Nothing is displayed, shared, sold or passed to
> anyone else. I place all orders myself through my own broker.
>
> Your Fee Schedule states that Non-Professional Clients may access EuroCTP Market Data free of
> charge via the EuroCTP website, and that a Data Licence is required "for any Non-Display Use".
> MiFIR Article 27h(1)(b) requires access free of charge to the consolidated tape for retail
> investors, and Article 27h(1)(e) requires the data to be machine-readable and usable for all
> users, including retail investors.
>
> Could you please answer in writing, with yes or no for each point, whether I as one private
> retail investor may, **free of charge**:
>
> 1. retrieve the data automatically once per trading day by a script (state the permitted
>    channel, for example website download, MyEuroCTP or Web API, and any request limit);
> 2. store the retrieved data permanently in a private database on my own systems;
> 3. process the data by machine, without displaying it, to calculate my own indicators, scores
>    and signals;
> 4. store the values I calculate from the data, for my own use only.
>
> If any of these requires the Data Licence or another fee, please say which one. I will then not
> use the data in that way. Please also send, or link to, the Market Data Policy dated 12 June
> 2026, the General Terms and Conditions, the MyEuroCTP Terms and Conditions, and the definitions
> of Display Use and Non-Display Use that apply to a retail investor.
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
> charge" with no restriction on Use other than distribution. Your EMDA General Terms define
> quantitative analysis as an "Other Non-Display Activity", and your website terms prohibit robots
> and automated tools. I would like to know how these fit together for my case.
>
> Could you please answer in writing, with yes or no for each point:
>
> 1. May I download the delayed post-trade files with a small script, once per trading day after
>    the close, at a low request rate you set? If yes, which channel and which limits apply, and
>    does the website ban on automated tools apply to this file service?
> 2. Do I need to register, apply as a natural user or sign an agreement first? If so, is that
>    free of charge for a private person?
> 3. May I store the downloaded files permanently in a private database on my own computer?
> 4. May I process the data by machine, without displaying it, to calculate my own indicators,
>    scores and buy/sell signals? Is this free under the Delayed Data terms, or is it non-display
>    use that requires a licence or fee under the EMDA and the Fee Schedule (1 October 2026)?
> 5. Does the provision that internal use of delayed data is not reportable or fee-liable (EMDA
>    Use Policy 2.4, as I understand it) apply to a private person without an EMDA?
> 6. May I store the values I calculate (indicators, scores, signals) for my own use only? Nothing
>    is shown, shared or distributed to anyone.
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
