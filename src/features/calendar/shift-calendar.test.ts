import { describe, expect, it } from "vitest"
import type { Shift } from "@/types/models"
import {
  buildShiftIcs,
  canAddToCalendar,
  escapeIcsText,
  foldIcsLine,
  googleCalendarUrl,
  shiftIcsFileName,
  toIcsDate,
} from "./shift-calendar"

const shift: Shift = {
  id: "abc123",
  workplaceId: "w1",
  postedBy: "maria",
  date: new Date(Date.UTC(2026, 10, 24)),
  startTime: new Date(Date.UTC(2026, 10, 24, 14, 0)),
  endTime: new Date(Date.UTC(2026, 10, 24, 22, 0)),
  role: "Senior Role",
  note: "Bring keys, please; front door",
  status: "approved",
  claimedBy: "me",
}
const now = new Date(Date.UTC(2026, 10, 20, 12, 30, 5))

describe("toIcsDate", () => {
  it("formats in UTC without separators", () => {
    expect(toIcsDate(shift.startTime)).toBe("20261124T140000Z")
  })
})

describe("escapeIcsText", () => {
  it("escapes special characters", () => {
    expect(escapeIcsText("a,b;c\\d\ne")).toBe("a\\,b\\;c\\\\d\\ne")
  })
})

describe("foldIcsLine", () => {
  it("leaves short lines alone", () => {
    expect(foldIcsLine("SUMMARY:Short")).toBe("SUMMARY:Short")
  })
  it("folds long lines at 75 bytes", () => {
    const folded = foldIcsLine("DESCRIPTION:" + "x".repeat(200))
    const lines = folded.split("\r\n")
    expect(lines.length).toBeGreaterThan(1)
    expect(lines[0]).toHaveLength(75)
    lines.slice(1).forEach((line) => {
      expect(line.startsWith(" ")).toBe(true)
      expect(new TextEncoder().encode(line).length).toBeLessThanOrEqual(75)
    })
    expect(lines.map((l, i) => (i ? l.slice(1) : l)).join("")).toBe("DESCRIPTION:" + "x".repeat(200))
  })
  it("never splits a multi-byte character", () => {
    const folded = foldIcsLine("SUMMARY:" + "é".repeat(60))
    folded.split("\r\n").forEach((line) => expect(new TextEncoder().encode(line).length).toBeLessThanOrEqual(75))
    expect(folded.replace(/\r\n /g, "")).toBe("SUMMARY:" + "é".repeat(60))
  })
})

describe("buildShiftIcs", () => {
  const ics = buildShiftIcs(shift, { workplaceName: "The Greatest Company", coveringFor: "Maria" }, now)

  it("is a single confirmed event with CRLF line endings", () => {
    expect(ics.startsWith("BEGIN:VCALENDAR\r\nVERSION:2.0\r\n")).toBe(true)
    expect(ics.endsWith("END:VCALENDAR\r\n")).toBe(true)
    expect(ics.match(/BEGIN:VEVENT/g)).toHaveLength(1)
    expect(ics).toContain("STATUS:CONFIRMED")
    expect(ics.replace(/\r\n/g, "")).not.toContain("\n")
  })

  it("has the shift's times, title, place and a stable id", () => {
    expect(ics).toContain("UID:shift-abc123@shiftswap")
    expect(ics).toContain("DTSTAMP:20261120T123005Z")
    expect(ics).toContain("DTSTART:20261124T140000Z")
    expect(ics).toContain("DTEND:20261124T220000Z")
    expect(ics).toContain("SUMMARY:Senior Role shift")
    expect(ics).toContain("LOCATION:The Greatest Company")
  })

  it("describes the swap and escapes the note", () => {
    const unfolded = ics.replace(/\r\n /g, "")
    expect(unfolded).toContain("Covering for Maria.")
    expect(unfolded).toContain("Note: Bring keys\\, please\\; front door")
  })

  it("adds a one-hour reminder", () => {
    expect(ics).toContain("BEGIN:VALARM")
    expect(ics).toContain("TRIGGER:-PT1H")
  })

  it("omits the location when there's no workplace name", () => {
    expect(buildShiftIcs(shift, {}, now)).not.toContain("LOCATION:")
  })
})

describe("shiftIcsFileName", () => {
  it("uses the role and local date", () => {
    const local = { ...shift, startTime: new Date(2026, 10, 24, 9) }
    expect(shiftIcsFileName(local)).toBe("shiftswap-senior-role-2026-11-24.ics")
  })
})

describe("googleCalendarUrl", () => {
  it("pre-fills a Google Calendar event", () => {
    const url = new URL(googleCalendarUrl(shift, { workplaceName: "Cafe" }))
    expect(url.origin + url.pathname).toBe("https://calendar.google.com/calendar/render")
    expect(url.searchParams.get("action")).toBe("TEMPLATE")
    expect(url.searchParams.get("text")).toBe("Senior Role shift")
    expect(url.searchParams.get("dates")).toBe("20261124T140000Z/20261124T220000Z")
    expect(url.searchParams.get("location")).toBe("Cafe")
  })
})

describe("canAddToCalendar", () => {
  const before = new Date(Date.UTC(2026, 10, 23))
  it("allows the coworker covering an upcoming approved shift", () => {
    expect(canAddToCalendar(shift, "me", before)).toBe(true)
  })
  it("rejects other users, unapproved shifts, and finished shifts", () => {
    expect(canAddToCalendar(shift, "maria", before)).toBe(false)
    expect(canAddToCalendar({ ...shift, status: "claimed" }, "me", before)).toBe(false)
    expect(canAddToCalendar(shift, "me", new Date(Date.UTC(2026, 10, 25)))).toBe(false)
  })
})
