import { CAIRO_TZ } from "./config";

/** The calendar day in Cairo as `YYYY-MM-DD`; the key every daily counter uses. */
export function cairoDayKey(now: Date): string {
  return new Intl.DateTimeFormat("en-CA", {
    timeZone: CAIRO_TZ,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(now);
}
