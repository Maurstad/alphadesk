// RLS through the real Supabase stack: two real users created in Supabase Auth, signed in with
// the public anon key, querying through PostgREST exactly like the web app would.
// Runs only against a LOCAL stack started by `supabase start` (CI). Never point it at a project.
// Uses Node's built-in fetch and test runner, so it needs no dependencies.
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { after, before, describe, test } from "node:test";

const API_URL = process.env.SUPABASE_URL;
const ANON_KEY = process.env.SUPABASE_ANON_KEY;
const SERVICE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!API_URL || !ANON_KEY || !SERVICE_KEY) {
  throw new Error("SUPABASE_URL, SUPABASE_ANON_KEY and SUPABASE_SERVICE_ROLE_KEY are required");
}
const host = new URL(API_URL).hostname;
if (host !== "127.0.0.1" && host !== "localhost") {
  throw new Error(`Refusing to run against ${host}: this test only runs against a local Supabase stack`);
}

async function call(path, { token = ANON_KEY, apikey = ANON_KEY, method = "GET", body, prefer } = {}) {
  const headers = { apikey, Authorization: `Bearer ${token}`, "Content-Type": "application/json" };
  if (prefer) headers.Prefer = prefer;
  const res = await fetch(`${API_URL}${path}`, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await res.text();
  return { status: res.status, data: text ? JSON.parse(text) : null };
}

const service = (path, opts = {}) => call(path, { ...opts, token: SERVICE_KEY, apikey: SERVICE_KEY });

async function createUser(label) {
  const email = `${label}-${randomUUID()}@example.test`;
  const password = `Test-${randomUUID()}`;
  const created = await service("/auth/v1/admin/users", {
    method: "POST",
    body: { email, password, email_confirm: true },
  });
  assert.equal(created.status, 200, `create ${label}: ${JSON.stringify(created.data)}`);
  const session = await call("/auth/v1/token?grant_type=password", {
    method: "POST",
    body: { email, password },
  });
  assert.equal(session.status, 200, `sign in ${label}: ${JSON.stringify(session.data)}`);
  return { id: created.data.id, token: session.data.access_token };
}

const as = (user) => (path, opts = {}) => call(path, { ...opts, token: user.token });

describe("RLS through Supabase Auth + PostgREST", () => {
  let a;
  let b;
  let asA;
  let asB;
  let instrumentId;
  let portfolioB;
  let backtestB;

  before(async () => {
    a = await createUser("user-a");
    b = await createUser("user-b");
    asA = as(a);
    asB = as(b);

    // Synthetic reference row written by the server role (obviously fake, year 2000).
    const inst = await service("/rest/v1/instruments", {
      method: "POST",
      prefer: "return=representation",
      body: { name: "Synthetic integration-test instrument", source: "manual", fetched_at: "2000-01-01T00:00:00Z" },
    });
    assert.equal(inst.status, 201, JSON.stringify(inst.data));
    instrumentId = inst.data[0].id;

    const model = await asB("/rest/v1/model_versions?select=id&model_key=eq.composite&version=eq.v0-spec");
    assert.equal(model.status, 200);
    assert.equal(model.data.length, 1, "seeded model version is readable by a signed-in user");

    const pf = await asB("/rest/v1/portfolios", {
      method: "POST",
      prefer: "return=representation",
      body: { name: "B portfolio" },
    });
    assert.equal(pf.status, 201, JSON.stringify(pf.data));
    portfolioB = pf.data[0].id;
    assert.equal(pf.data[0].user_id, b.id);

    const bt = await asB("/rest/v1/backtest_runs", {
      method: "POST",
      prefer: "return=representation",
      body: {
        model_version_id: model.data[0].id,
        name: "B private run",
        config: {},
        in_sample_start: "2000-01-01",
        in_sample_end: "2000-06-30",
        out_of_sample_start: "2000-07-01",
        out_of_sample_end: "2000-12-31",
      },
    });
    assert.equal(bt.status, 201, JSON.stringify(bt.data));
    backtestB = bt.data[0].id;
    assert.equal(bt.data[0].user_id, b.id, "creator owns the backtest");

    const settings = await asB("/rest/v1/user_settings", { method: "POST", body: { fundamental_weight: 0.3 } });
    assert.equal(settings.status, 201, JSON.stringify(settings.data));
    const watch = await asB("/rest/v1/watchlist_items", { method: "POST", body: { instrument_id: instrumentId } });
    assert.equal(watch.status, 201, JSON.stringify(watch.data));
  });

  after(async () => {
    for (const user of [a, b]) {
      if (user) await service(`/auth/v1/admin/users/${user.id}`, { method: "DELETE" });
    }
    if (instrumentId) {
      await service(`/rest/v1/watchlist_items?instrument_id=eq.${instrumentId}`, { method: "DELETE" });
      await service(`/rest/v1/instruments?id=eq.${instrumentId}`, { method: "DELETE" });
    }
  });

  test("user A cannot read user B's private rows", async () => {
    for (const table of ["portfolios", "backtest_runs", "user_settings", "watchlist_items", "positions", "trades"]) {
      const res = await asA(`/rest/v1/${table}?select=*`);
      assert.equal(res.status, 200, table);
      assert.deepEqual(res.data, [], `${table} must be empty for A`);
    }
  });

  test("user A cannot change or delete user B's rows", async () => {
    const upd = await asA(`/rest/v1/portfolios?id=eq.${portfolioB}`, {
      method: "PATCH",
      prefer: "return=representation",
      body: { name: "changed by A" },
    });
    assert.deepEqual(upd.data, []);
    const del = await asA(`/rest/v1/backtest_runs?id=eq.${backtestB}`, {
      method: "DELETE",
      prefer: "return=representation",
    });
    assert.deepEqual(del.data, []);

    const pf = await asB(`/rest/v1/portfolios?id=eq.${portfolioB}&select=name`);
    assert.equal(pf.data[0].name, "B portfolio");
    const bt = await asB(`/rest/v1/backtest_runs?id=eq.${backtestB}&select=id`);
    assert.equal(bt.data.length, 1);
  });

  test("user A cannot write into user B's portfolio or create rows owned by B", async () => {
    const pos = await asA("/rest/v1/positions", {
      method: "POST",
      body: {
        portfolio_id: portfolioB,
        instrument_id: instrumentId,
        quantity: 1,
        average_cost: 1,
        cost_currency: "USD",
        opened_at: "2000-01-03T00:00:00Z",
      },
    });
    assert.equal(pos.status, 403, JSON.stringify(pos.data));
    const settings = await asA("/rest/v1/user_settings", { method: "POST", body: { user_id: b.id } });
    assert.equal(settings.status, 403, JSON.stringify(settings.data));
  });

  test("owns_portfolio answers only for the caller", async () => {
    const res = await asA("/rest/v1/rpc/owns_portfolio", { method: "POST", body: { p_portfolio_id: portfolioB } });
    assert.equal(res.status, 200);
    assert.equal(res.data, false);
    const own = await asB("/rest/v1/rpc/owns_portfolio", { method: "POST", body: { p_portfolio_id: portfolioB } });
    assert.equal(own.data, true);
  });

  test("signed-in users can read but not write shared market data", async () => {
    const read = await asA(`/rest/v1/instruments?id=eq.${instrumentId}&select=id`);
    assert.equal(read.status, 200);
    assert.equal(read.data.length, 1);
    const write = await asA("/rest/v1/instruments", {
      method: "POST",
      body: { name: "not allowed", source: "manual", fetched_at: "2000-01-01T00:00:00Z" },
    });
    assert.equal(write.status, 403, JSON.stringify(write.data));
    const fx = await asA("/rest/v1/fx_rates", {
      method: "POST",
      body: {
        base_currency: "USD",
        quote_currency: "NOK",
        rate_date: "2000-01-03",
        rate: 1,
        source: "manual",
        fetched_at: "2000-01-03T18:00:00Z",
        observed_at: "2000-01-03T16:00:00Z",
        available_at: "2000-01-03T17:00:00Z",
      },
    });
    assert.equal(fx.status, 403, JSON.stringify(fx.data));
  });

  test("a user cannot mark their own backtest as succeeded", async () => {
    const res = await asB(`/rest/v1/backtest_runs?id=eq.${backtestB}`, {
      method: "PATCH",
      body: { status: "running" },
    });
    assert.equal(res.status, 403, JSON.stringify(res.data));
  });

  test("anonymous requests see nothing", async () => {
    for (const table of ["instruments", "instrument_listings", "portfolios", "backtest_runs", "user_settings"]) {
      const res = await call(`/rest/v1/${table}?select=*`);
      assert.notEqual(res.status, 200, `anon must not read ${table}`);
    }
    const rpc = await call("/rest/v1/rpc/owns_portfolio", { method: "POST", body: { p_portfolio_id: portfolioB } });
    assert.notEqual(rpc.status, 200, "anon must not call owns_portfolio");
  });
});
