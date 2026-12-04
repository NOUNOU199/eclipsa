# Observation Request Page — Requirement Checklist

Source: `AstroGaze_Describe_the_Observation_Specification.md` sections 1–9.
Every line maps to a spec requirement. Status is ticked during verification.

## 1. Targets — What do you want to observe?

- [x] 1.0 Targets is the first section of the page
- [x] 1.1 Search input uses the exact placeholder (name / catalogue example)
- [x] 1.1 Common object names supported
- [x] 1.1 Catalogue identifiers supported (Messier, NGC, IC)
- [x] 1.1 Alternative names / aliases supported
- [x] 1.1 Partial text matching supported
- [x] 1.1 Suggestions start after ~2–3 characters
- [x] 1.1 Short debounce before requesting suggestions
- [x] 1.1 Each suggestion shows name
- [x] 1.1 Each suggestion shows catalogue identifier if available
- [x] 1.1 Each suggestion shows category
- [x] 1.1 Each suggestion shows thumbnail or category glyph
- [x] 1.1 Each suggestion shows a short identifying detail
- [x] 1.1 Initial list limited to ~5–8 relevant results
- [x] 1.1 Loading state
- [x] 1.1 Empty-results state
- [x] 1.1 Clear-search control
- [x] 1.1 Keyboard navigation + mouse/touch selection
- [x] 1.2 Category filters (All, Planets, Moon, Nebulae, Galaxies, Clusters, Stars, Constellations, Other)
- [x] 1.2 Category filter works together with text search
- [x] 1.2 Changing category never removes selected targets
- [x] 1.3 Beginner entry: "I know what I want to see, but I don't know the object's name."
- [x] 1.3 Goal choices (Planets, Galaxies, Nebulae, Clusters, Naked-eye bright)
- [x] 1.3 Suggested objects for chosen goal
- [x] 1.3 User must confirm which suggestions to add (no auto-add)
- [x] 1.4 Multiple selected targets without closing search
- [x] 1.4 Selected targets shown as removable chips / compact cards
- [x] 1.4 Each selected target editable
- [x] 1.4 Target name (catalogue-filled, editable for custom)
- [x] 1.4 Priority: Must see / Important / Optional
- [x] 1.4 Technique: Visual / Photography / Both
- [x] 1.4 Time needed in minutes with sensible suggested default
- [x] 1.4 Optional special event window start + end
- [x] 1.4 Target list supports reordering (drag + keyboard)
- [x] 1.4 Note that final schedule may reorder targets by visibility/direction/equipment

## 2. Locations — Where would you like to observe?

- [x] 2.0 Clearly distinguish starting location, preferred area, search radius
- [x] 2.0 Starting location is NOT treated as a preferred area
- [x] 2.1 Location search input with exact placeholder
- [x] 2.1 Search for city or address
- [x] 2.1 Use current location with explicit permission handling
- [x] 2.1 Select a point on a map
- [x] 2.1 Edit / replace selected location
- [x] 2.1 Explanation that location is used to calculate journey to sites
- [x] 2.2 Add more than one preferred area
- [x] 2.2 Per area: name / map location
- [x] 2.2 Per area: search radius
- [x] 2.2 Per area: remove action
- [x] 2.2 Per area: edit action
- [x] 2.2 "Add another area" action
- [x] 2.2 Map preview shows start, areas, approximate radii
- [x] 2.2 Candidate sites appear later (reserved, not faked)
- [x] 2.2 Add area by place search OR map point
- [x] 2.3 Search preference: around preferred areas
- [x] 2.3 Search preference: anywhere within travel limit
- [x] 2.3 Fixed observation point mode
- [x] 2.4 Radius slider with displayed value
- [x] 2.4 Radius numeric distance input with unit
- [x] 2.4 Suggested distance presets + custom
- [x] 2.4 Radius is a geographical distance, not travel time (labelled)
- [x] 2.5 Exact question "How long are you willing to travel to reach an observation site?"
- [x] 2.5 Maximum one-way travel time from starting location
- [x] 2.5 Slider or numeric input with custom value
- [x] 2.5 Selected duration displayed clearly
- [x] 2.5 Radius vs travel time kept separate
- [x] 2.5 No promise every location inside radius is reachable in time (note)

## 3. Dates and time — When are you available?

- [x] 3.1 Multiple individual, non-consecutive dates selectable
- [x] 3.1 Remove a selected date
- [x] 3.1 See all selected dates clearly
- [x] 3.1 Add more dates later
- [x] 3.1 Not restricted to a contiguous range (no implied range)
- [x] 3.2 Earliest departure field
- [x] 3.2 Latest return home field
- [x] 3.2 Return deadline includes packing, walking back, travel back
- [x] 3.2 Return time not interpreted as end of observation
- [x] 3.3 Local time zone used for schedule display
- [x] 3.3 Time zone visible in request summary
- [x] 3.3 Midnight crossing handled as one observing trip with correct dates
- [x] 3.4 Optional event constraint: event start
- [x] 3.4 Optional event constraint: event end
- [x] 3.4 Event related target
- [x] 3.4 Optional event note
- [x] 3.4 Event window treated as scheduling constraint, not a note

## 4. Transport and access preferences

- [x] 4.1 Transport mode: Car / Walking / Other
- [x] 4.2 Parking: Required / Preferred / Not needed
- [x] 4.3 Walking distance options
- [x] 4.4 Access preference: Easy / Avoid difficult roads / No special preference
- [x] 4.5 Route preference: Fastest / Avoid difficult roads / No preference
- [x] 4.6 Fields optional unless transport mode makes them necessary
- [x] 4.7 Never label a site accessible when evidence unknown (explicit unknown)

## 5. Equipment — What will you use?

- [x] 5.1 Equipment type: Naked eye / Binoculars / Telescope / Camera / Telescope + camera / Other
- [x] 5.2 Telescope: name/model, aperture, focal length, mount type, tracking, slew limits, meridian flip
- [x] 5.2 Binoculars: magnification, objective diameter
- [x] 5.2 Astrophotography: camera, lens/telescope, mount/tracking, accessories
- [x] 5.2 Other: name + free text
- [x] 5.3 Estimated setup time
- [x] 5.3 Accessories affecting observation
- [x] 5.3 Optional equipment-limitation notes
- [x] 5.4 "I don't know" on technical details
- [x] 5.4 Unknown limits stay unknown (never silently defaulted)
- [x] 5.4 Select existing equipment profile
- [x] 5.4 Edit profile for this plan
- [x] 5.4 Save current configuration as profile
- [x] 5.4 Gear snapshot preserved on compare

## 6. Additional notes and preferences

- [x] 6.1 Optional notes field with exact placeholder
- [x] 6.2 Optional — not required
- [x] 6.3 Structured constraints not replaced by notes (warning note shown)

## 7. Review and validation

- [x] 7.1 Summary: selected targets and priorities
- [x] 7.1 Summary: technique and estimated time per target
- [x] 7.1 Summary: selected dates
- [x] 7.1 Summary: earliest departure
- [x] 7.1 Summary: latest return home
- [x] 7.1 Summary: starting location
- [x] 7.1 Summary: preferred areas + radii
- [x] 7.1 Summary: max one-way travel time
- [x] 7.1 Summary: transport and access preferences
- [x] 7.1 Summary: equipment + relevant limits
- [x] 7.1 Summary: unknown / incomplete information
- [x] 7.1 Check required information present
- [x] 7.1 Check at least one target OR confirmed beginner goal
- [x] 7.1 Check at least one valid (non-past) date
- [x] 7.1 Check departure/return constraints valid (midnight crossing allowed)
- [x] 7.1 Check target durations provided or defaulted
- [x] 7.1 Check total time budget not obviously incompatible
- [x] 7.1 Check equipment internally consistent
- [x] 7.1 Missing/conflicting info: explain exactly which field
- [x] 7.1 Direct action to edit that field
- [x] 7.1 Preserve all other entered information
- [x] 7.1 Keep request as draft on failure
- [x] 7.1 Never silently discard targets / change constraints
- [x] 7.2 Save as draft works while incomplete
- [x] 7.2 Save as draft allows return to dashboard
- [x] 7.2 Save as draft allows resuming later
- [x] 7.2 Compare validates request
- [x] 7.2 Compare freezes inputs and gear snapshot when valid
- [x] 7.2 Compare starts site comparison workflow
- [x] 7.2 Primary action makes clear describing -> comparing (no final site yet)

## 8. Suggested page layout

- [x] 8.1 Page heading + short explanation
- [x] 8.2 Sections in order: Targets, Locations, Dates/time, Transport, Equipment, Notes, Review, Actions
- [x] 8.3 Desktop main form column + request summary panel
- [x] 8.4 Summary updates as form is filled
- [x] 8.5 Smaller screens stack sections and keep actions reachable
- [x] 8.6 Expandable advanced equipment / access details
- [x] 8.7 Important fields visible; not an overwhelming questionnaire

## 9. Interaction and implementation recommendations

- [x] 9.1 Autocomplete starts ~2–3 chars, debounced
- [x] 9.2 Object names + catalogue IDs supported
- [x] 9.3 Text search combined with category filter
- [x] 9.4 Selected targets preserved during further searching
- [x] 9.5 Loading / no-results / error states
- [x] 9.6 Multiple targets, areas and dates
- [x] 9.7 Every selected item removable and editable
- [x] 9.8 Selections not lost when filters/search change
- [x] 9.9 Location search + map pin selection
- [x] 9.10 Start kept separate from preferred area
- [x] 9.11 Radius shown separately from max travel time
- [x] 9.12 Reachability depends on route/access evidence (explained)
- [x] 9.13 Essential fields first; advanced behind expanders
- [x] 9.14 Editable defaults and "I don't know" choices
- [x] 9.15 Beginners not forced into technical details
- [x] 9.16 Draft preserves values on failed validation
- [x] 9.17 Incomplete drafts allowed
- [x] 9.18 Resume later and continue
- [x] 9.19 Clear when validated and when frozen for comparison
- [x] 9.20 Confirmed vs unknown information distinguished
- [x] 9.21 No invented route/access/weather/equipment values
- [x] 9.22 Missing info impact explained

## 10. Core workflow vs interface extensions

- [x] 10.1 Core: observing date + local time zone
- [x] 10.2 Core: earliest departure + latest finish/return
- [x] 10.3 Core: starting location
- [x] 10.4 Core: maximum journey time
- [x] 10.5 Core: transport / access needs
- [x] 10.6 Core: named targets + priorities
- [x] 10.7 Core: visual/photographic technique
- [x] 10.8 Core: time needed per target
- [x] 10.9 Core: equipment type, mount limits, setup, accessories
- [x] 10.10 Core: validation + gear snapshot
- [x] 10.11 Core: save incomplete draft
- [x] 10.12 Extension: catalogue autocomplete (flag)
- [x] 10.13 Extension: category filters (flag)
- [x] 10.14 Extension: beginner goal suggestions (flag)
- [x] 10.15 Extension: multiple preferred areas (flag)
- [x] 10.16 Extension: per-area search radius (flag)
- [x] 10.17 Extension: map preview with pins + circles (map is core, not flagged)
- [x] 10.18 Extension: multiple non-consecutive dates
- [x] 10.19 Extension: detailed transport/parking/walking (flag)
- [x] 10.20 Extension: live summary panel (flag)

## Cross-cutting design / quality (prompt)

- [x] Night-vision mode persisted in localStorage
- [x] Interactive map: MapLibre, lazy-loaded, geodesic radius circles
- [x] Map: place by click, drag, radius handle, select, fit, zoom, legend
- [x] Map: accessible fallback + list is source of truth
- [x] Autosave debounced 800ms + on blur + status in rail
- [x] Frozen requests read-only
- [x] Reduced motion respected
- [x] No emoji, no lorem ipsum
- [x] Strict TypeScript build passes, lint passes


## Verification log

- `npm run build` — passes (TypeScript + Vite).
- `npm test` — 23 Vitest tests pass.
- `npm run lint` — passes; advisory warnings only (React hook/compiler suggestions, matching existing project warnings).
- Playwright QA — `scripts/observation-qa.mjs`, all viewport flows green:
  - empty, filled, validation errors, night vision, confirmation dialog captured at 1440x900, 1920x1080, 1280x720, 820x1180, 390x844.
  - map: click-to-place start, two click-placed areas, geodesic circles, radius handle drag updates the live number input, list selection highlights the map, Esc returns to Pan, fixed-site keeps area data, blocked tiles leave the form usable.
  - no horizontal scroll at every viewport.
  - draft reload restores values from `/plan/:id/edit`.
  - compare with errors focuses the issues list; after fixing, freeze writes a gear snapshot and navigates to `/plan/:id/compare`.
