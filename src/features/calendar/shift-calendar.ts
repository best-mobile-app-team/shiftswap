import type { Shift } from "@/types/models"

/**
 * Builds calendar entries for an approved shift.
 *
 * - `buildShiftIcs` makes a standard .ics file (RFC 5545). iPhone opens it
 *   with "Add to Calendar"; Android, Outlook and macOS Calendar import it too.
 * - `googleCalendarUrl` opens Google Calendar's "new event" page pre-filled,
 *   which is the quickest path on Android.
 */

export interface CalendarDetails {
  /** e.g. "The Greatest Company" — shown as the event location. */
  workplaceName?: string
  /** e.g. "Maria" — whose shift this was before the swap. */
  coveringFor?: string
}

/** 2026-11-24T14:00:00.000Z → 20261124T140000Z */
export function toIcsDate(date: Date) {
  return date.toISOString().replace(/[-:]/g, "").replace(/\.\d{3}/, "")
}

/** Escapes text for an .ics value: backslash, semicolon, comma and new lines. */
export function escapeIcsText(text: string) {
  return text.replace(/\\/g, "\\\\").replace(/;/g, "\\;").replace(/,/g, "\\,").replace(/\r?\n/g, "\\n")
}

/** .ics lines must be at most 75 bytes; longer lines continue on the next line after a space. */
export function foldIcsLine(line: string) {
  const encoder = new TextEncoder()
  const parts: string[] = []
  let current = ""
  for (const char of line) {
    const limit = parts.length === 0 ? 75 : 74 // continuation lines start with a space
    if (encoder.encode(current + char).length > limit) {
      parts.push(current)
      current = char
    } else {
      current += char
    }
  }
  parts.push(current)
  return parts.join("\r\n ")
}

export function shiftEventTitle(shift: Shift) {
  return `${shift.role || "Shift"} shift`
}

export function shiftEventDescription(shift: Shift, details: CalendarDetails = {}) {
  const lines = ["Approved shift swap from ShiftSwap."]
  if (details.coveringFor) lines.push(`Covering for ${details.coveringFor}.`)
  if (shift.note) lines.push(`Note: ${shift.note}`)
  return lines.join("\n")
}

export function buildShiftIcs(shift: Shift, details: CalendarDetails = {}, now = new Date()) {
  const lines = [
    "BEGIN:VCALENDAR",
    "VERSION:2.0",
    "PRODID:-//ShiftSwap//Approved Shift//EN",
    "CALSCALE:GREGORIAN",
    "METHOD:PUBLISH",
    "BEGIN:VEVENT",
    `UID:shift-${shift.id}@shiftswap`,
    `DTSTAMP:${toIcsDate(now)}`,
    `DTSTART:${toIcsDate(shift.startTime)}`,
    `DTEND:${toIcsDate(shift.endTime)}`,
    `SUMMARY:${escapeIcsText(shiftEventTitle(shift))}`,
    `DESCRIPTION:${escapeIcsText(shiftEventDescription(shift, details))}`,
    ...(details.workplaceName ? [`LOCATION:${escapeIcsText(details.workplaceName)}`] : []),
    "STATUS:CONFIRMED",
    "BEGIN:VALARM",
    "ACTION:DISPLAY",
    `DESCRIPTION:${escapeIcsText(shiftEventTitle(shift))} starts in 1 hour`,
    "TRIGGER:-PT1H",
    "END:VALARM",
    "END:VEVENT",
    "END:VCALENDAR",
  ]
  return lines.map(foldIcsLine).join("\r\n") + "\r\n"
}

/** e.g. "shiftswap-server-2026-11-24.ics" */
export function shiftIcsFileName(shift: Shift) {
  const role = (shift.role || "shift").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") || "shift"
  const d = shift.startTime
  const day = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`
  return `shiftswap-${role}-${day}.ics`
}

export function googleCalendarUrl(shift: Shift, details: CalendarDetails = {}) {
  const params = new URLSearchParams({
    action: "TEMPLATE",
    text: shiftEventTitle(shift),
    dates: `${toIcsDate(shift.startTime)}/${toIcsDate(shift.endTime)}`,
    details: shiftEventDescription(shift, details),
  })
  if (details.workplaceName) params.set("location", details.workplaceName)
  return `https://calendar.google.com/calendar/render?${params.toString()}`
}

/** Only the coworker who is now working an approved, not-yet-finished shift needs it on their calendar. */
export function canAddToCalendar(shift: Shift, userId: string, now = new Date()) {
  return shift.status === "approved" && shift.claimedBy === userId && shift.endTime.getTime() > now.getTime()
}
