"use client";

import { Search } from "lucide-react";
import { useRouter } from "next/navigation";
import { useState, type FormEvent } from "react";

import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { parseSymbol } from "@/lib/symbol";

export function SymbolSearch({ initial = "" }: { initial?: string }) {
  const router = useRouter();
  const [value, setValue] = useState(initial);
  const [error, setError] = useState<string | null>(null);

  function onSubmit(e: FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const parsed = parseSymbol(value);
    if (!parsed.ok) {
      setError(parsed.error);
      return;
    }
    setError(null);
    router.push(`/stocks/${encodeURIComponent(parsed.symbol)}`);
  }

  return (
    <form onSubmit={onSubmit} className="flex flex-col gap-1" role="search" noValidate>
      <div className="flex gap-1.5">
        <label htmlFor="symbol" className="sr-only">
          Symbol
        </label>
        <Input
          id="symbol"
          name="symbol"
          value={value}
          onChange={(e) => setValue(e.target.value)}
          placeholder="Symbol, e.g. MSFT or SAP.DE"
          autoComplete="off"
          spellCheck={false}
          maxLength={20}
          aria-invalid={error ? true : undefined}
          aria-describedby={error ? "symbol-error" : undefined}
          className="w-56"
        />
        <Button type="submit" variant="outline">
          <Search aria-hidden />
          Analyze
        </Button>
      </div>
      {error ? (
        <p id="symbol-error" className="text-[11px] text-negative">
          {error}
        </p>
      ) : null}
    </form>
  );
}
