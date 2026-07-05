import { clsx } from "clsx";
import { twMerge } from "tailwind-merge";

/**
 * cn — shadcn-standard class merge helper.
 *
 * Combines clsx (conditional class names) with tailwind-merge
 * (deduplicates conflicting Tailwind utilities so the LAST
 * intended class wins, e.g. <Button className="bg-red-500">
 * correctly overrides the default bg-ocean-500).
 *
 * Drop-in replacement for the previous custom cn() — supports
 * strings, arrays, and { className: boolean } object maps.
 */
export function cn(...inputs) {
  return twMerge(clsx(inputs));
}
