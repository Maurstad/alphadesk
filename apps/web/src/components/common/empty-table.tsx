import { EmptyState } from "@/components/common/empty-state";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";

interface EmptyTableProps {
  columns: readonly string[];
  emptyTitle: string;
  emptyDescription?: string;
  caption: string;
}

/** Table with defined columns and an honest empty body. */
export function EmptyTable({ columns, emptyTitle, emptyDescription, caption }: EmptyTableProps) {
  return (
    <Table>
      <caption className="sr-only">{caption}</caption>
      <TableHeader>
        <TableRow>
          {columns.map((c) => (
            <TableHead key={c}>{c}</TableHead>
          ))}
        </TableRow>
      </TableHeader>
      <TableBody>
        <TableRow>
          <TableCell colSpan={columns.length} className="h-auto p-0">
            <EmptyState title={emptyTitle} description={emptyDescription} />
          </TableCell>
        </TableRow>
      </TableBody>
    </Table>
  );
}
