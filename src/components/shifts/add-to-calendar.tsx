"use client"

import { CalendarPlus } from "lucide-react"
import { Button } from "@/components/ui/button"
import {
  buildShiftIcs,
  googleCalendarUrl,
  shiftIcsFileName,
  type CalendarDetails,
} from "@/features/calendar/shift-calendar"
import type { Shift } from "@/types/models"

/** iPhone/iPad Safari (iPadOS reports itself as a Mac with touch). */
function isAppleMobile() {
  const ua = navigator.userAgent
  return /iPad|iPhone|iPod/.test(ua) || (/Macintosh/.test(ua) && navigator.maxTouchPoints > 1)
}

/**
 * "Add to Calendar" for an approved shift.
 * iPhone: opens the .ics in Safari, which shows the system "Add to Calendar" sheet.
 * Everywhere else: downloads the .ics (Android, Outlook and desktop calendars import it),
 * plus a one-tap Google Calendar link.
 */
export function AddToCalendar({ shift, details = {} }: { shift: Shift; details?: CalendarDetails }) {
  function addToCalendar() {
    const ics = buildShiftIcs(shift, details)
    if (isAppleMobile()) {
      window.location.href = `data:text/calendar;charset=utf-8,${encodeURIComponent(ics)}`
      return
    }
    const url = URL.createObjectURL(new Blob([ics], { type: "text/calendar;charset=utf-8" }))
    const link = document.createElement("a")
    link.href = url
    link.download = shiftIcsFileName(shift)
    document.body.appendChild(link)
    link.click()
    link.remove()
    setTimeout(() => URL.revokeObjectURL(url), 1000)
  }

  return (
    <div className="flex flex-col gap-2">
      <Button type="button" onClick={addToCalendar}>
        <CalendarPlus className="size-4" />
        Add to Calendar
      </Button>
      <a
        className="text-center text-sm underline"
        href={googleCalendarUrl(shift, details)}
        target="_blank"
        rel="noopener noreferrer"
      >
        Or add to Google Calendar
      </a>
    </div>
  )
}
