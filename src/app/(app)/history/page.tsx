"use client"

import { ArrowRight, History } from "lucide-react"
import { useEffect, useState } from "react"
import { EmptyState } from "@/components/layout/empty-state"
import { PageHeader } from "@/components/layout/page-header"
import { ShiftListSkeleton } from "@/components/shifts/shift-card"
import { Badge } from "@/components/ui/badge"
import { Card, CardAction, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card"
import { formatShiftWhen } from "@/features/shifts/list-shifts"
import { loadSwapHistory, type SwapHistoryEntry } from "@/features/shifts/swap-history"
import { useAuth } from "@/providers/auth-provider"
import { useServices } from "@/providers/services-provider"

type HistoryState = { status: "loading" } | { status: "error" } | { status: "ready"; entries: SwapHistoryEntry[] }

export default function SwapHistoryPage() {
  const auth = useAuth()
  const services = useServices()
  const user = auth.status === "signedIn" ? auth.user : null
  const [state, setState] = useState<HistoryState>({ status: "loading" })

  useEffect(() => {
    if (!user) return
    let active = true
    loadSwapHistory(services, user)
      .then((entries) => active && setState({ status: "ready", entries }))
      .catch(() => active && setState({ status: "error" }))
    return () => {
      active = false
    }
  }, [services, user])

  return (
    <>
      <PageHeader title="Swap History" description="Shift swaps a manager approved at your workplace." />
      {state.status === "loading" && <ShiftListSkeleton />}
      {state.status === "error" && (
        <p role="alert" className="text-sm text-destructive">Could not load swap history. Try again.</p>
      )}
      {state.status === "ready" && state.entries.length === 0 && (
        <EmptyState
          icon={History}
          title="No completed swaps yet"
          description="When a manager approves a claimed shift, it shows up here."
        />
      )}
      {state.status === "ready" && state.entries.length > 0 && (
        <ul className="flex flex-col gap-3" aria-label="Completed swaps">
          {state.entries.map(({ shift, postedByName, coveredByName, isPast }) => (
            <li key={shift.id}>
              <Card className={isPast ? "opacity-80" : undefined}>
                <CardHeader>
                  <CardTitle>{formatShiftWhen(shift.startTime, shift.endTime)}</CardTitle>
                  <CardDescription>{shift.role}</CardDescription>
                  <CardAction>
                    <Badge variant={isPast ? "outline" : "default"}>{isPast ? "Completed" : "Upcoming"}</Badge>
                  </CardAction>
                </CardHeader>
                <CardContent className="flex items-center gap-2 text-sm">
                  <span>{postedByName}</span>
                  <ArrowRight className="size-4 text-muted-foreground" aria-label="handed off to" />
                  <span className="font-medium">{coveredByName}</span>
                  <span className="text-muted-foreground">covered</span>
                </CardContent>
              </Card>
            </li>
          ))}
        </ul>
      )}
    </>
  )
}
