-- AlphaDesk seed: LOCAL DEVELOPMENT ONLY. Runs on `supabase db reset`, never in production.
-- Contains reference data only (exchange identifiers from ISO 10383).
-- It must never contain prices, fundamentals, scores or any other market data.

insert into public.exchanges (mic, name, country_code, region, currency, timezone) values
  ('XNYS', 'New York Stock Exchange', 'US', 'US', 'USD', 'America/New_York'),
  ('XNAS', 'Nasdaq', 'US', 'US', 'USD', 'America/New_York'),
  ('XLON', 'London Stock Exchange', 'GB', 'EUROPE', 'GBP', 'Europe/London'),
  ('XETR', 'Xetra', 'DE', 'EUROPE', 'EUR', 'Europe/Berlin'),
  ('XPAR', 'Euronext Paris', 'FR', 'EUROPE', 'EUR', 'Europe/Paris'),
  ('XAMS', 'Euronext Amsterdam', 'NL', 'EUROPE', 'EUR', 'Europe/Amsterdam'),
  ('XBRU', 'Euronext Brussels', 'BE', 'EUROPE', 'EUR', 'Europe/Brussels'),
  ('XMIL', 'Euronext Milan', 'IT', 'EUROPE', 'EUR', 'Europe/Rome'),
  ('XMAD', 'Bolsa de Madrid', 'ES', 'EUROPE', 'EUR', 'Europe/Madrid'),
  ('XSWX', 'SIX Swiss Exchange', 'CH', 'EUROPE', 'CHF', 'Europe/Zurich'),
  ('XSTO', 'Nasdaq Stockholm', 'SE', 'EUROPE', 'SEK', 'Europe/Stockholm'),
  ('XCSE', 'Nasdaq Copenhagen', 'DK', 'EUROPE', 'DKK', 'Europe/Copenhagen'),
  ('XHEL', 'Nasdaq Helsinki', 'FI', 'EUROPE', 'EUR', 'Europe/Helsinki'),
  ('XOSL', 'Euronext Oslo Børs', 'NO', 'EUROPE', 'NOK', 'Europe/Oslo')
on conflict (mic) do nothing;

-- Composite model definition from the product specification. Status 'draft': no module
-- is implemented yet, so nothing may be computed with it.
insert into public.model_versions (model_key, version, description, parameters, status) values (
  'composite',
  'v0-spec',
  'Composite score weights from the Phase 1 product specification. Modules not implemented.',
  '{"weights": {"trend": 0.25, "momentum": 0.25, "relative_strength": 0.20,
    "fundamental_quality": 0.15, "volume": 0.10, "risk_quality": 0.05}}'::jsonb,
  'draft'
) on conflict (model_key, version) do nothing;
