import { describe, expect, it } from "vitest";

import { parseSymbol } from "@/lib/symbol";

describe("parseSymbol", () => {
  it.each([
    ["msft", "MSFT"],
    [" brk.b ", "BRK.B"],
    ["EQNR.OL", "EQNR.OL"],
    ["SAP.DE", "SAP.DE"],
    ["NOVO-B.CO", "NOVO-B.CO"],
    ["RDS-A", "RDS-A"],
    ["EQNR%2EOL", "EQNR.OL"],
  ])("%s -> %s", (input, expected) => {
    const r = parseSymbol(input);
    if (expected === null) expect(r.ok).toBe(false);
    else expect(r).toEqual({ ok: true, symbol: expected });
  });

  it.each(["", "   ", "<script>", "A".repeat(21), "../etc", "AAPL;DROP", "a b", 42, null])(
    "rejects %s",
    (input) => {
      expect(parseSymbol(input).ok).toBe(false);
    },
  );
});
