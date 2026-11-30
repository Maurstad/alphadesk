import { z } from "zod";

/**
 * Public (browser-visible) configuration. Only NEXT_PUBLIC_* values belong here.
 * The Supabase anon key is designed to be public; it is protected by RLS.
 * Never add service-role keys or provider API keys to this file.
 */
const publicSchema = z.object({
  NEXT_PUBLIC_SUPABASE_URL: z.url().optional(),
  NEXT_PUBLIC_SUPABASE_ANON_KEY: z.string().min(20).optional(),
});

export type PublicEnv = z.infer<typeof publicSchema>;

export function readPublicEnv(source: Record<string, string | undefined> = {
  NEXT_PUBLIC_SUPABASE_URL: process.env.NEXT_PUBLIC_SUPABASE_URL,
  NEXT_PUBLIC_SUPABASE_ANON_KEY: process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY,
}): PublicEnv {
  const cleaned = Object.fromEntries(
    Object.entries(source).map(([k, v]) => [k, v === "" ? undefined : v]),
  );
  const parsed = publicSchema.safeParse(cleaned);
  if (!parsed.success) {
    // Misconfiguration must be visible, but must not crash the UI.
    console.error("Invalid public environment configuration", z.treeifyError(parsed.error));
    return {};
  }
  return parsed.data;
}

export function isSupabaseConfigured(env: PublicEnv = readPublicEnv()): boolean {
  return Boolean(env.NEXT_PUBLIC_SUPABASE_URL && env.NEXT_PUBLIC_SUPABASE_ANON_KEY);
}
