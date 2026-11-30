import "server-only";

import { z } from "zod";

/** Server-only configuration. Importing this from a client component fails the build. */
const serverSchema = z.object({
  QUANT_API_URL: z.url().default("http://127.0.0.1:8000"),
});

export function readServerEnv() {
  const parsed = serverSchema.safeParse({ QUANT_API_URL: process.env.QUANT_API_URL || undefined });
  return parsed.success ? parsed.data : serverSchema.parse({});
}
