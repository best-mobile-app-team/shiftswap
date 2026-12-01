import { describe, expect, it, vi } from "vitest"
import type { Shift, User } from "@/types/models"
import { loadSwapHistory } from "./swap-history"

const now = new Date(2026, 10, 28, 12, 0)
const viewer: User = { id: "me", email: "me@x.com", displayName: "Me", workplaceId: "w1", role: "Server", isManager: false }

function shift(id: string, day: number, overrides: Partial<Shift> = {}): Shift {
  return {
    id,
    workplaceId: "w1",
    postedBy: "maria",
    date: new Date(2026, 10, day),
    startTime: new Date(2026, 10, day, 9),
    endTime: new Date(2026, 10, day, 17),
    role: "Server",
    note: "",
    status: "approved",
    claimedBy: "alex",
    ...overrides,
  }
}

const people: Record<string, User> = {
  maria: { ...viewer, id: "maria", displayName: "Maria" },
  alex: { ...viewer, id: "alex", displayName: "Alex" },
}

function repos(list: Shift[]) {
  return {
    shifts: { listApproved: vi.fn().mockResolvedValue(list) },
    users: { get: vi.fn(async (id: string): Promise<User | null> => people[id] ?? null) },
  }
}

describe("loadSwapHistory", () => {
  it("lists approved swaps newest first with names", async () => {
    const r = repos([shift("older", 20), shift("newer", 30, { claimedBy: "me" })])
    const history = await loadSwapHistory(r, viewer, now)
    expect(history.map((h) => h.shift.id)).toEqual(["newer", "older"])
    expect(history[0]).toMatchObject({ postedByName: "Maria", coveredByName: "You", isPast: false })
    expect(history[1]).toMatchObject({ postedByName: "Maria", coveredByName: "Alex", isPast: true })
    expect(r.shifts.listApproved).toHaveBeenCalledWith("w1")
  })

  it("returns nothing for a user without a workplace", async () => {
    const r = repos([shift("a", 20)])
    expect(await loadSwapHistory(r, { ...viewer, workplaceId: "" }, now)).toEqual([])
    expect(r.shifts.listApproved).not.toHaveBeenCalled()
  })

  it("skips anything that isn't a completed swap", async () => {
    const r = repos([shift("ok", 20), shift("open", 21, { status: "open", claimedBy: null }), shift("noone", 22, { claimedBy: null })])
    expect((await loadSwapHistory(r, viewer, now)).map((h) => h.shift.id)).toEqual(["ok"])
  })

  it("falls back to 'A coworker' when a name can't be loaded", async () => {
    const r = repos([shift("a", 20, { postedBy: "gone", claimedBy: "missing" })])
    r.users.get.mockImplementation(async (id: string) => {
      if (id === "gone") throw new Error("offline")
      return null
    })
    expect(await loadSwapHistory(r, viewer, now)).toMatchObject([{ postedByName: "A coworker", coveredByName: "A coworker" }])
  })

  it("caps the list", async () => {
    const r = repos([shift("a", 20), shift("b", 21), shift("c", 22)])
    expect(await loadSwapHistory(r, viewer, now, 2)).toHaveLength(2)
  })
})
