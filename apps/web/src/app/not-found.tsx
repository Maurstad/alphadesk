import Link from "next/link";

export default function NotFound() {
  return (
    <div className="flex min-h-dvh flex-col items-center justify-center gap-2 text-xs">
      <p className="text-muted">Page not found.</p>
      <Link href="/dashboard" className="text-accent underline-offset-2 hover:underline">
        Back to dashboard
      </Link>
    </div>
  );
}
