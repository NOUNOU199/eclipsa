npm i react-router-dom @fontsource/space-mono
## Dashboard override
For /dashboard and app screens: font Space Mono, square corners (0 to 2px radius), flat tiles, no shadows or gradients, no glass blur. Palette: page #131315, tile #1E1E21, text #F2F2EE, secondary #8C8C88, hairline #2E2E32, accent blue #52668F, accent beige #B7B6A9. The landing page keeps its own style.
//Implement the AstroGaze signed-in dashboard in this Vite + React + TypeScript project. Follow AGENTS.md, including the "Dashboard override". Use plain CSS, no UI libraries. Use mock data only (no backend). Run `npm run build` at the end and fix all errors.

SETUP
- Add react-router-dom routes: "/" (existing landing page, do not touch), "/dashboard", and placeholders "/signin", "/signup", "/plan/new", "/plans", "/history", "/community", "/darkness". The placeholders render a simple page with the route name.
- Files: src/pages/Dashboard.tsx, src/dashboard/{TopBar,Tile,ResumeTrip,LatestTrip,SavedPlans,LatestSession,FollowingFeed,DarknessCheck,TargetsCompleted,DraftProgress,NewPlanCta}.tsx, src/dashboard/mock.ts, src/dashboard/types.ts, src/styles/dashboard.css.
- Import "@fontsource/space-mono" in the dashboard entry.

TYPES (types.ts, matching the domain model)
- TripState = "siteConfirmed" | "travelling" | "setUp" | "observing" | "paused"
- Trip { id, planName, state, startsAtLabel }
- PlanSummary { id, name, dateLabel, instrument: "telescope" | "binoculars" | "camera" | "naked eye", status: "draft" | "ready" }
- EndedTrip { id, siteName, dateLabel, outcome: "finished" | "stoppedEarly" | "cancelledBeforeObserving", targetsDone, targetsTotal }
- SessionSummary { activeMinutes, dateLabel, targetsDone, targetsTotal, skippedNote?, recentMinutes: { label: string; minutes: number }[] }
- FeedItem { id, handle, caption, thumbUrl }
- DashboardData { observer: { displayName, handle }, ticker: { label, value }[], resumeTrip: Trip | null, savedPlans: PlanSummary[], totalPlans: number, latestTrip: EndedTrip | null, latestSession: SessionSummary | null, feed: FeedItem[], draftProgress: { percent, nextStep } | null }
- mock.ts exports a full `mockData` and an `emptyData` (new user). A `?empty=1` query param on /dashboard switches to emptyData. Wrap the fetch in an async `getDashboard()` function so a real API can replace it later.

LAYOUT AND STYLE
- Page background #131315. Top bar 48px: left a 3x3 dot-grid icon, a divider, nav links DASHBOARD (active), PLANS, HISTORY, COMMUNITY (React Router links); center a ticker of label/value pairs (MOON 62%, DARK FROM 18:41, CLOUDS 12%, DEW GAP 6C, WIND 9 KM/H, TIME ZONE UTC+1) that scrolls slowly only if it overflows; right the avatar circle, name and handle.
- Bento grid, max-width 1280px, 4 columns, 6px gaps, tiles #1E1E21 with 0px radius. Labels: 11px uppercase, letter-spacing 0.08em, #8C8C88, top-left. Big numerals 64 to 72px with a small gray "/ total" suffix at the bottom-right. Big content at the bottom of each tile. A reusable <Tile> component handles label, optional top-right control and variant ("default" | "blue" | "beige").
- Grid areas, desktop:
  Row 1: Resume trip (col 1, blue), Saved plans (col 2, spans 2 rows), Latest observing session (cols 3-4, with a bar chart in pure SVG/CSS).
  Row 2: Latest trip (col 1, compact, under Resume), then under row 1: Following feed (col 1), Darkness check (col 2, tall blue editorial tile), Targets completed (col 3), Draft progress (col 4, SVG ring gauge), Plan a new night (cols 3-4, beige strip, primary CTA linking to /plan/new).
  Arrange the exact rows so nothing overlaps; use CSS grid-template-areas and adjust until it looks balanced at 1440px.
- Tablet 768: 2 columns. Mobile 390: 1 column in this order: Resume trip, Plan a new night, Saved plans, Darkness check, Latest session, Targets completed, Draft progress, Latest trip, Following feed. Mobile bottom tab bar (Dashboard, Plans, History, Community); the top ticker becomes a horizontal scroller.

TILE CONTENT
- Resume trip (blue): big text of the state in uppercase, a 4-dot progress line (Site confirmed, Travelling, Set up, Observing; "paused" highlights Observing with a "PAUSED" tag), plan name small, a white round "↗" button "Resume" linking to /trip/:id. Empty state: "NO OPEN TRIP", "Start a plan to begin." and a "New plan" button.
- Latest trip: big targetsDone with "/ targetsTotal TARGETS", an outlined status tag (FINISHED, STOPPED EARLY, CANCELLED BEFORE OBSERVING), site and date, link "OPEN HISTORY →" to /history. Empty state: "No trips yet."
- Saved plans: big count of savedPlans with "/ 10", up to 3 rows (name, date, instrument tag, status tag, "↗" on hover), footer "TOTAL SAVED {totalPlans}" and "VIEW ALL →" to /plans. Empty state: thin line-art crescent moon (inline SVG) and "No plans yet. Describe a night to begin."
- Latest observing session: tabs "5 10 ALL" that change the number of bars; big "2H 41M" formatted from activeMinutes with a note "ACTIVE TIME, {dateLabel}"; bars in beige-gray with the latest in blue and a tooltip on hover ("161 MIN, 06 DEC"). Empty state: "No sessions yet. Your first observation will appear here."
- Following feed: big feed count with "/ 10 SHOWN", a 3x2 grid of square grayscale thumbnails (CSS filter: grayscale(1); use local placeholder SVGs, no remote images), handle on hover. Never show coordinates. Empty state: "Follow observers to see their sessions here." with a "Discover" button linking to /community.
- Darkness check (blue): thin white line-art of concentric circles and a radial line, cropped by the tile edge; title "CHECK A SKY'S DARKNESS"; small text "Source: dated light-pollution map, 2024. Estimates have limits."; an underlined input "Enter a place or use my location"; on submit show a mock result "BORTLE 3 (EST.)" or "UNKNOWN" when the input is "unknown"; link "PLAN FROM THIS LOCATION →" to /plan/new?from=lookup. 4 page dots at the bottom.
- Targets completed: big targetsDone "/ targetsTotal", a 1px progress line in blue, and the skippedNote in tiny gray.
- Draft progress: SVG ring gauge (blue arc on a #2E2E32 track) with the percent in the center, label "DRAFT PROGRESS", caption "Next: {nextStep}" and "CONTINUE →" to /plan/new. Hide the tile when draftProgress is null and let neighbors fill the space.
- Plan a new night (beige #B7B6A9, text #151517): big uppercase "PLAN A NEW NIGHT", tiny "STEP 01 / DESCRIBE THE OBSERVATION", a black round "↗" button. For emptyData this tile spans the full width of row 1 and is the most prominent.

INTERACTION AND QUALITY
- Tile hover: background #232327 and the "↗" button fills white; blue and beige tiles darken slightly. Numbers count up over 400ms on load; tiles fade in with a 40ms stagger. Respect prefers-reduced-motion (no animation).
- All tiles are real <section> elements with aria-labels; buttons and links have visible focus rings; keep AA contrast. No emojis, no gradients.
- Include a loading skeleton (flat gray tiles) while getDashboard() resolves.

When done, show the file tree and how to switch between mock data and empty state.
