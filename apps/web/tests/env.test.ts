import { describe, expect, it, vi } from "vitest";

import { isSupabaseConfigured, readPublicEnv } from "@/lib/env";

describe("public env", () => {
  it("treats empty values as unset", () => {
    const env = readPublicEnv({ NEXT_PUBLIC_SUPABASE_URL: "", NEXT_PUBLIC_SUPABASE_ANON_KEY: "" });
    expect(env).toEqual({});
    expect(isSupabaseConfigured(env)).toBe(false);
  });

  it("accepts a valid configuration", () => {
    const env = readPublicEnv({
      NEXT_PUBLIC_SUPABASE_URL: "http://127.0.0.1:54321",
      NEXT_PUBLIC_SUPABASE_ANON_KEY: "x".repeat(40),
    });
    expect(isSupabaseConfigured(env)).toBe(true);
  });

  it("rejects an invalid URL without throwing", () => {
    const spy = vi.spyOn(console, "error").mockImplementation(() => {});
    expect(readPublicEnv({ NEXT_PUBLIC_SUPABASE_URL: "not a url" })).toEqual({});
    expect(spy).toHaveBeenCalled();
    spy.mockRestore();
  });
});
