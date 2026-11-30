# ShiftSwap starter app: setup

SwiftUI + Firebase Auth + Cloud Firestore. iOS 26.

## What works
- Sign up / log in with email and password (#6)
- Create a workplace (you become manager) or join one with a 6-character invite code (#7)
- Post a shift: date, start, end, role, optional note (#8)
- Live feed of open shifts at your workplace, soonest first (#9)
- Shift detail and claim (#10)
- Manager approve or decline; declined shifts go back on the feed (#11)
- My Shifts: posted and claimed (#13)
- Profile: name, role, workplace, invite code with share, leave workplace, log out (#14)

## Not built yet (good next issues)
- #12 push notifications, #15 feed filter, #16 add to calendar, #17 swap history,
  #18 multiple workplaces, #19 uncovered-in-24-hours view

## Files
| File | What it does |
|---|---|
| ShiftSwapApp.swift | App entry, configures Firebase, creates the two stores |
| Models.swift | AppUser, Workplace, Shift (matches README schema) |
| SessionStore.swift | Auth, profile, workplace join/create |
| ShiftStore.swift | Live shift list + post/claim/approve/decline/cancel |
| RootView.swift | Routes login → join workplace → tabs |
| AuthView.swift | Login / Sign Up |
| JoinWorkplaceView.swift | Join with code or create workplace |
| FeedView.swift | Feed, ShiftRow, StatusBadge |
| PostShiftView.swift | Post form |
| ShiftDetailView.swift | Detail, claim, manager approve/decline |
| MyShiftsView.swift | Posted / Claimed |
| ProfileView.swift | Profile and settings |

## Firestore collections
`users/{uid}`, `workplaces/{id}`, `shifts/{id}`. Rules in `firestore.rules`.
