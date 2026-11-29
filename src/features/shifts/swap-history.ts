import type { ShiftRepository } from "@/services/shifts/shift-repository"
import type { UserRepository } from "@/services/users/user-repository"
import type { Shift, User } from "@/types/models"

/** One completed swap: the original poster handed the shift to the coworker who covered it. */
export interface SwapHistoryEntry {
  shift: Shift
  postedByName: string
  coveredByName: string
  /** True once the shift has ended; false for approved swaps that are still coming up. */
  isPast: boolean
}

type Repos = { shifts: Pick<ShiftRepository, "listApproved">; users: Pick<UserRepository, "get"> }

/** Most recent shift first. */
const byNewest = (a: Shift, b: Shift) => b.startTime.getTime() - a.startTime.getTime()

async function displayNames(users: Repos["users"], ids: string[], viewer: User) {
  const names = new Map<string, string>()
  await Promise.all(
    [...new Set(ids)].map(async (id) => {
      if (id === viewer.id) return names.set(id, "You")
      const person = await users.get(id).catch(() => null)
      names.set(id, person?.displayName || "A coworker")
    }),
  )
  return names
}

/**
 * Loads the workplace's completed swaps (shifts a manager approved),
 * newest first, with the poster's and coverer's names filled in.
 */
export async function loadSwapHistory(
  { shifts, users }: Repos,
  viewer: User,
  now = new Date(),
  limit = 50,
): Promise<SwapHistoryEntry[]> {
  if (!viewer.workplaceId) return []
  const approved = (await shifts.listApproved(viewer.workplaceId))
    .filter((shift) => shift.status === "approved" && shift.claimedBy)
    .sort(byNewest)
    .slice(0, limit)

  const ids = approved.flatMap((shift) => [shift.postedBy, shift.claimedBy as string])
  const names = await displayNames(users, ids, viewer)

  return approved.map((shift) => ({
    shift,
    postedByName: names.get(shift.postedBy) ?? "A coworker",
    coveredByName: names.get(shift.claimedBy as string) ?? "A coworker",
    isPast: shift.endTime.getTime() <= now.getTime(),
  }))
}
