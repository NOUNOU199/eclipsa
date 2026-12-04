# AstroGaze | System design with observer profiles and community

**Edition 4 · 4 December 2026**

AstroGaze helps observers plan a trip, record what they actually see and share a finished observing session with other observers. The dashboard brings together the active plan, the latest trip, the latest observing session and activity from followed observers.

**Hackathon scope.** Build one complete journey in one region, from choosing a target and comparing sites to finishing a session and opening its shared version from a second account. The nine planning and field modules run alongside a Profiles and Community component in the same backend. Section 5 defines the AI and ML entry points for the next implementation phase.

## 1. What the design gets right and what to change

The brief poses seven observing problems. The original design connects them to nine modules, four observing profiles, a standalone darkness lookup and a live replanning loop. Account, arrival and history flows complete the journey.

| Brief question | Already in your design | Change needed and how to demonstrate it |
| --- | --- | --- |
| Q1. Why does a clear sky still give a bad observation? | Atmospheric and equipment modules, dew-point calculation, different priorities by observing type | Connect each risk to a target, piece of equipment and action. In a clear-sky example show dew risk for exposed optics, gust risk for a long exposure, and moonlight affecting a faint galaxy. Seeing means steadiness of air. Transparency means how well light passes through it. Give each its own source and unknown state. |
| Q2. Which hours work with my equipment? | Time-dependent suitability and observing windows | Ask for earliest departure, latest finish or return, setup time and required minutes per target. Show the best continuous usable interval and which constraint ends it. Allow the interval to cross midnight. |
| Q3. Where should I go? | Darkness, elevation, road access, nearby locations and horizon analysis | Evaluate the actual target list at each site. Route to a known access or parking point. Account for the final walk, setup surface, access hours and return drive. An unknown access status needs an explicit label. A site can be dark and still lose every requested target. |
| Q4. How dark is this site without a meter? | Sky darkness estimator using maps or satellite and ground observations | Give source, reference date, viewing direction and uncertainty. Offer an approximate Bortle range when there is a documented, locally checked mapping. Explain what that range means for the chosen target. Keep tonight's Moon separate from the site's background light pollution. |
| Q5. What order should I use? | Astronomical positions, visibility, priorities and equipment constraints | Check the *whole* observation against the local skyline, Moon, available time, telescope movement and mount limits. Include reasons for skipped targets. Show the draft before departure and refresh it at arrival. |
| Q6. What should I do in the field? | Live Flight Deck, equipment advice, dark adaptation and human factors | Give one next action, direction and height in the sky, time left, actionable gear advice and a dim red interface. Apply night mode to maps and dialogs too. Let the observer mark done, skipped, blocked or paused. Include a checklist built from their own gear. |
| Q7. What happens when reality changes? | Monitor, propose revised schedule, user accepts or declines | Accept a changed position, late arrival, new forecast, local obstruction, change of gear or delay. Replan remaining targets only. Show what changed and why, preserve the old plan and keep completed observations. If no valid target remains, offer to pause or finish. |

Your diagram also lists stray light, fatigue, forgotten gear, satellite trails and aircraft. A local note or blocked-direction report covers stray light. A checklist covers missing gear. Pause, resume and a planned finish cover fatigue without trying to infer alertness from a phone. Satellite and aircraft overlays can wait until a photography use case justifies their data and maintenance costs.

## 2. What the user actually sees

1. **Landing → register or log in → dashboard.** Show New Plan, Resume Trip, Latest Trip, Latest Observing Session and navigation to Community and My Profile. An observer with no activity sees an empty state and New Plan. Darkness Lookup remains available for checking a pin independently.
2. **New plan.** Ask for observing date, starting location, whether to stay there or search nearby, maximum travel time and available hours. Ask what the user wants to see, what matters most, whether they will look or take photos, and what gear they have. Offer defaults they can edit. A beginner can choose “planets” and see suggested named targets before confirming.
3. **Compare places.** Include the starting point when observing there is possible. Every card shows the site, route duration, recommended departure, setup allowance, observing period, which priority targets fit, access status and the main drawback. Opening a card previews the ordered schedule. A future date outside forecast coverage gets a provisional astronomy-only plan.
4. **Select, save, then travel if needed.** Save for later, Start trip or I'm already here. Show the route to the access point and the final approach separately. Cache the confirmed plan and its timestamps before departure.
5. **Arrival and setup.** Ask for location permission when travel tracking starts. With the app visible, look for multiple recent accurate fixes within the arrival area. Offer a suggested initial radius of 150 m and dwell of 60 s, configurable by site. Reject old fixes and large uncertainty. Distinguish parking from the observing spot. Confirm setup with “Ready to observe.” Provide “I've arrived” if location is unavailable, and recheck on returning from a navigation app. Stop location updates at trip end. Reliable background arrival while the phone is locked would require a separate mobile implementation and device tests. [Browser location and permission](https://developer.mozilla.org/en-US/docs/Web/API/Geolocation_API) · [Position update rules](https://www.w3.org/TR/geolocation/)
6. **Live Flight Deck.** Show Now, Next, where to point, usable minutes and an equipment action. Display temperature, humidity, dew point, gusts and cloud cover with source, valid time and age. Label values “forecast for this location,” “station reading” or “reported here.” A local “west blocked” report should affect western targets without ending the entire session.
7. **Finish and history.** Save the trip and its observing session to the owner’s history. Show planned versus actual times, observed and skipped targets, changes and notes. “Plan again” creates a new plan using the old targets and gear with fresh conditions.
8. **Preview and share.** After the session has synced, open the private summary and choose Share Session. Review the activity card, write an optional caption and explicitly publish it. The owner can unpublish it later.
9. **Explore other observers.** Search by handle or name, open a profile and browse published sessions. Follow the observer to see future and recent published activity in the Community feed. Open a shared session to see what they observed and which gear they chose to share.

### The assistant in the user journey

A beginner says “I want to see Orion and be home by eleven.” The assistant asks which Orion target they mean, confirms the origin, gear and home-by time, then submits M1’s structured request. On a site card it explains the limiting interval using the returned evidence. In the field, “trees block the southeast” becomes a scoped obstruction report for the observer to confirm. All resulting revisions use the same accept/decline controls as a manual change.

### From the dashboard to an observing decision

```mermaid
flowchart TD
    n0["Dashboard"]
    n1["Darkness lookup"]
    n2["New plan"]
    n3["Resume trip"]
    n4["Stay at selected pin"]
    n5["Search nearby"]
    n6["Schedule one site"]
    n7["Compare site schedules"]
    n8["Flight Deck"]
    n0 --> n1
    n0 --> n2
    n0 --> n3
    n2 --> n4
    n2 --> n5
    n4 --> n6
    n5 --> n7
    n6 -->|Start here| n8
    n7 -->|Select and arrive| n8
    n3 --> n8
    n8 --> saved["Save trip and session"]
    saved --> profile["My Profile"]
    saved -->|Publish by choice| community["Community feed"]
    community --> other["Observer profile"]
```

The map pin can be anywhere. Device location is useful for arrival. A user who only wants the darkness estimate can finish at the lookup.

## 3. Decomposition of the nine modules

| Module from your drawing | Main inputs | Responsibility and returned data | First implementation |
| --- | --- | --- | --- |
| M1 Observation requirements | Origin, optional fixed site, date and time zone, available interval, targets, priorities, mode, gear, travel budget | A validated request with explicit defaults and units | Forms, catalogue search, saved gear presets |
| M2 Atmospheric conditions | Site, time, weather, aerosol or dust data, optional astronomical forecast | Time series of cloud, precipitation, dew and gust risks, seeing and transparency estimates where available, data quality | Open-Meteo Weather, optional Air Quality and 7Timer ASTRO, deterministic risk rules |
| M3 Sky darkness | Coordinates, dated darkness map or model, quality metadata | Site background brightness at the zenith (straight overhead), approximate class range when supported, confidence and date | World Atlas lookup, later CatBoost. Offer the same output to standalone lookup and site comparison |
| M4 Geography and route | Origin, candidate sites, access points, elevation, local obstructions | Route duration and distance, walking/setup allowance, access confidence, skyline height by compass direction | Curated sites, openrouteservice, Copernicus elevation data and editable local overrides |
| M5 Astronomy | Site, elevation, UTC time grid, target catalogue, moving-body positions | Target direction and height over time, twilight, Moon height/illumination/separation, transit and visibility | Astropy and Astroplan. Curated OpenNGC targets, moving-body calculations for Moon and planets, JPL Horizons for reference checks |
| M6 Equipment | Observing mode, aperture, focal length, mount type, tracking, slew speed, estimated setup and exposure lengths | Fit or limits per target, transition and flip times, checklist and advice | Editable presets, conservative defaults, versioned rules. Missing mount details lower confidence |
| M7 Site recommendation | M1–M6 outputs and a provisional schedule per site from M8 | Ranked feasible sites with matched windows, route, target coverage and trade-offs | Filter impossible choices, compare priority coverage, then quality and travel |
| M8 Observation planning | One site, time grid, target requirements, conditions, horizon and equipment | Ordered intervals, transitions, pointing directions and reasons for omissions | Start with a small deterministic scheduler. Reuse it for site previews, the selected plan and replanning |
| M9 Live Flight Deck | Confirmed plan, actual arrival, updated inputs, equipment and user's progress | Current and next action, alerts, proposed revisions, actual record | Browser location, refresh on foreground/resume, event log, offline cache, accept/decline |

**Profiles and Community.** A cross-cutting backend component manages profiles, following, private history and shared session cards. It reads the completed trip and session through the history service. A publication has its own audience and allowed fields. M7 and M8 use the same site and scheduling contracts for all users.

**How the pieces connect.** M1 asks M4 for reachable candidates. M2–M6 provide the evidence for each. For every candidate, M7 calls M8 with that one site. M8 returns a schedule and never calls M7. M7 compares those results. When the user chooses, M9 opens the selected schedule. A change at that site calls M8 again. Only an explicit request to change site starts another comparison. This avoids a circular dependency between ranking places and planning times.

**Do not count a factor twice.** M5 owns Sun/Moon geometry. M3 owns baseline artificial brightness. A single suitability calculation inside the planner combines them with atmospheric conditions, equipment and the target. M7 compares the resulting plans. The baseline Bortle label stays the same when the Moon rises, while the target's tonight score may fall.

### Who computes the recommendation?

```mermaid
flowchart TD
    n0["M1 · Request and map pin"]
    n1["M4 · Reachable sites and skyline"]
    n2["M2/M3 · Atmosphere and darkness"]
    n3["M5/M6 · Target geometry and gear"]
    n4["M7 · Request a draft per candidate"]
    n5["M8 · Schedule one site"]
    n6["M7 · Compare returned drafts"]
    n7["M9 · Selected site in the field"]
    n0 --> n1
    n1 --> n4
    n4 -->|One site per call| n5
    n2 --> n5
    n3 --> n5
    n5 -->|Preview for comparison| n6
    n6 -->|Selected version| n7
    n7 -->|Local change| n5
    n5 -->|Revision for review| n7
```

M7 appears twice to show the request and comparison stages of one module. On a local change, M8 returns the revision directly to the Flight Deck for review. Only a change of site triggers another ranking.

## 4. How to make an explainable recommendation

Use a draft per-site schedule as the unit of comparison. The following algorithm is a proposed first version. Time steps and weights are tunable engineering choices.

1. Search a local list of permitted or documented sites within the user's travel budget. Record the limitations of the access information. Use a routing time matrix for shortlisting. Fetch detailed directions when a user opens or selects a site. Handle unavailable routes separately from zero travel time.
2. Compute the earliest usable start at each site. Add drive, walk and setup to the departure time. If the user has a return deadline, subtract packing, return walk and drive from the end. Trim to opening hours and the requested date window.
3. Evaluate each target on a five-minute grid. At every step compare its height to the skyline in its current direction, including local overrides. Apply the target's twilight rule, equipment and mount limits. A deep-sky imaging session and a Moon observation need different darkness rules. Check boundary crossings and mount transitions more precisely before confirming slots.
4. Score feasible slots with visible components for clouds, contrast against the sky, stability for the chosen equipment, and target height. Keep target type (planet, deep sky, event) separate from technique (visual, imaging, naked eye). This allows both planetary photography and naked-eye meteor watching. Record which components lack evidence. Missing data must not improve a score.
5. Place high-priority targets with the earliest closing windows first. Reserve complete durations, telescope movement, settling time and any required mount flip. Try swapping the order if a high-priority target was missed. For larger lists, maximize priority-weighted completed blocks with OR-Tools CP-SAT using the same constraints. A heuristic returns a feasible suggestion without guaranteeing a global optimum.
6. Compare sites by completed must-see targets, weighted target coverage, quality of scheduled intervals and the user's travel preference. Present trade-offs rather than hiding every difference in one number. If nothing meets the hard constraints, show the limiting constraint and a concrete change the user can make.
7. During the session, refresh inputs when forecasts update, when the app resumes and when the user reports a change. Recalculate from the actual time and position. Preserve finished targets and protect an exposure already in progress unless the user interrupts it. Keep the accepted version active until the user accepts a material change. Immediately label an affected slot unusable even if the user declines the replacement.

**Worked example with invented values.** The user leaves at 20:00 and needs 15 minutes to set up. Site A takes 45 minutes to reach. Its western ridge hides the priority galaxy at 21:10. Only ten usable minutes remain for a twenty-minute exposure. Site B takes 25 minutes to reach, with an open western horizon until 21:30. The user can start there at 20:40 and finish the exposure at 21:00. Site B wins even if Site A is darker. If actual setup ends at 21:18, the app should explain that twelve minutes remain and offer a shorter user-approved observation or the next feasible target. This one example exercises routing, horizon, timing, equipment, ranking and live adaptation.

### Two sites, one 20-minute exposure

```mermaid
gantt
    title Site readiness and remaining visibility
    dateFormat HH:mm
    axisFormat %H:%M
    section Darker A
    Drive and setup :a1, 20:00, 60m
    Usable window :crit, a2, 21:00, 10m
    section Brighter B
    Drive and setup :b1, 20:00, 40m
    Priority exposure :done, b2, 20:40, 20m
    Remaining visibility :b3, 21:00, 30m
```

Illustrative local times. Site A has only 10 continuous minutes. Site B can finish the exposure by 21:00 and still has 30 minutes before the target disappears.

## 5. Machine learning decisions

No trained model is required by the brief. Implement the complete workflow with baseline estimates first. Use independent evaluation to decide which learned predictions deserve to replace a baseline.

| Decision | Training examples and features | Evaluation and release condition |
| --- | --- | --- |
| **First ML experiment. CatBoost regression for baseline sky brightness.** Target is a quality-screened, clear, moonless, zenith SQM reading in mag/arcsec². Higher values mean darker skies. | Match ground instrument readings to monthly VIIRS average radiance, valid observation count, surrounding radiance at several distances, elevation, month and observation date. Track site, station and instrument identity for grouping. Screen twilight, lunar conditions, clouds, orientation and duplicates. Exclude visual estimates from instrument labels. | Compare with a median baseline, a simple radiance regression, and an atlas baseline converted to comparable units under documented assumptions. Hold out entire geographic regions and stations, and test later dates. Report MAE in mag/arcsec², error by region and low-coverage cases. Use empirical prediction intervals only after testing their coverage on held-out sites. If the candidate region lacks support, show the dated map estimate and mark local accuracy unknown. |
| **Possible second model. LightGBM for dew impacts.** Begin with a narrowly defined outcome such as “optics fogged during the next 30 minutes.” | Log explicit yes/no/unknown reports with time, equipment, dew protection, forecast issue time, air temperature, dew point, humidity, wind and weather trends. Train only with independently observed outcomes. A skipped target or missing report is not a negative label. | Compare against the temperature-minus-dew-point rule. Split by trip, site and time. Check missed events, false alarms and probability calibration. Keep rule-based warnings until the new model shows an improvement on unseen sessions. |
| **Optional later model. Cloud detection from sky images.** Useful only if you add a camera workflow. | Standardized night-sky photos with human cloud labels, camera information and exposure metadata. Start with a small image classifier for whole-sky states. Use U-Net for direction-specific cloud masks if labeled masks and camera alignment exist. | Split by camera, site and night. Test on moonlit and dark scenes. Use class recall or mask intersection-over-union, depending on output. Keep manual “clouds in this direction” available. |

**Scope of the first model.** VIIRS gives upward radiance, not a measurement of what a person sees looking west. Its monthly product has a coverage band and a zero radiance pixel can be unobserved. Globe at Night includes citizen-science reports and a separate instrument-monitoring network. Inspect the actual files before deciding that enough usable local labels exist. For a rough Bortle range, document the assumed mapping, compare it with independent field ratings if available and display overlap. Start with one site-level zenith estimate. A directional warning can use a local report or a known light source. Directional brightness numbers would require a directional physical model or aligned observations with viewing direction. [VIIRS product and bands](https://developers.google.com/earth-engine/datasets/catalog/NOAA_VIIRS_DNB_MONTHLY_V1_VCMCFG) · [Globe at Night data](https://globeatnight.org/maps-data/) · [World Atlas data, 2016 release](https://doi.org/10.5880/GFZ.1.4.2016.001)

**Atmospheric intelligence can ship immediately.** Use forecast variables for cloud, precipitation, gust and dew risk. The temperature–dew-point gap is evidence of risk, not a lens temperature measurement. Optional 7Timer ASTRO provides seeing and transparency forecasts with their own times and resolution. Keep these as forecast estimates. Missing specialist data can be shown as unknown. Compute target positions, route, arrival and schedule with geometry, routing and rules. The conversational assistant uses the planner’s evidence and confirmed actions described in section 2. [Open-Meteo weather](https://open-meteo.com/en/docs) · [7Timer ASTRO](https://7timer.info/doc.php?lang=en)

### When a sky-brightness model enters the plan

```mermaid
flowchart TD
    n0["Matched SQM readings and features"]
    n1["Train CatBoost offline"]
    n2["Evaluate on unseen sites and dates"]
    n3["Publish validated model"]
    n4["Use dated map baseline"]
    n5["M3 · Return estimate and provenance"]
    n6["M8 · Evaluate contrast in target window"]
    n0 --> n1
    n1 --> n2
    n2 -->|Improves baseline| n3
    n2 -->|Insufficient support| n4
    n3 -->|Within coverage| n5
    n4 --> n5
    n5 --> n6
```

Model selection happens offline. At request time M3 selects an available estimate for the site. M5 supplies lunar geometry separately.

## 6. Architecture and technology

**Deploy one mobile-friendly web app, one Python backend and one database.** Keep the nine domain modules as Python packages with typed inputs and outputs. A single application can call them directly, making it easy to inspect how one recommendation was produced. Isolate external data calls behind provider adapters, so a missing provider or a later model can be handled in one place.

| Layer | Recommended choice | Role |
| --- | --- | --- |
| Web client | React, TypeScript, Vite, Leaflet, service worker and IndexedDB | Forms, site comparison, route, foreground arrival, low-light Flight Deck, cached schedule and pending field events |
| Account | Supabase Auth | Sign-up, login, reset and user identity. FastAPI validates tokens and enforces owner access or community visibility on each read. |
| Profiles and Community | FastAPI and PostgreSQL | Store observer profiles, recent sessions, following and publications. Serve a chronological feed from publication records with visibility checks. |
| API and calculations | Python, FastAPI, Pydantic, Astropy, Astroplan, Rasterio | Routing of requests, validation, scheduling and two astronomy paths for fixed objects and moving bodies |
| Database | Managed PostgreSQL with PostGIS, SQLAlchemy and Alembic migrations | Spatial search, saved plans, trips, revisions, events and reusable data snapshots. One managed Postgres instance is enough. |
| Terrain, catalogue and sky data | Regional elevation crop, curated access points, OpenNGC subset, dated World Atlas crop, versioned model file | Precompute site skylines and map lookups. Store large rasters separately from relational rows. Retain units, source and version. |
| External services | Open-Meteo, optional 7Timer, openrouteservice, JPL Horizons for validation or moving-body data | Cache by location, time range and provider version. Batch routing. Set timeouts, retry limits and stale-data labels. Load regional astronomy data ahead of the field trip. |
| Deployment and refresh | Static web hosting, one HTTPS Python container, managed database | Start with on-demand calculation and periodic foreground polling during an active trip. If recomputation outgrows request time, add a worker from the same codebase with a database-backed job queue. |
| ML workflow | pandas, scikit-learn, CatBoost and versioned model metadata | Offline training with spatial splits. Load a validated artifact for inference. Record training snapshot, features, units, metrics, domain and release version. |

**External documentation.** Astroplan describes target positions, rise/set times and observing constraints. Horizons provides moving-body ephemerides. openrouteservice separates route directions from travel-time matrices. [Astroplan](https://astroplan.readthedocs.io/en/latest/) · [JPL Horizons](https://ssd-api.jpl.nasa.gov/doc/horizons.html) · [openrouteservice endpoints](https://giscience.github.io/openrouteservice/v9.10.0/api-reference/endpoints/) · [OpenNGC catalogue](https://github.com/mattiaverga/OpenNGC)

**Data contract between modules.** Each time-dependent result carries site ID and coordinates, valid-from and valid-to UTC, source and issue time when available, retrieval time, units, quality flag, and model or rules version. A target-dependent result also has target ID and equipment profile. Each site proposal contains route duration, arrival and setup estimate, observing interval, draft schedule, missed-target reasons, limitations and evidence IDs. Use the site's named time zone for display and resolve the observing night across midnight.

**Failure handling.** When offline, load the accepted schedule and local pointing table, queue progress marks on the device, show the time of the last weather update, and sync on reconnect. When a forecast is missing, keep astronomy results and label weather unknown. When a route is missing, withhold the travel-ready recommendation until access is established. If new weather matters only to a later target, display the change once. Ended trips stop refresh and location collection.

## 7. Database design

Shared catalogue and environmental data can be reused across users. A plan belongs to one user. A trip records one execution of a plan. A schedule version records what was suggested at a particular point. An observation event records what actually happened. Those distinctions make resuming, comparing and replaying trips possible.

| Table | Key fields and relationships | Purpose |
| --- | --- | --- |
| auth.users / profiles | user_id PK referencing managed identity, unique normalized handle, display_name, bio, avatar reference, community_visible, display settings, default time zone | Personal preferences and profile identity. The community response includes only opted-in profile fields. |
| equipment_profiles | id PK, owner_id FK, name, instrument type, aperture_mm, focal_length_mm, mount type, tracking, slew_deg_s, flip settings, setup_min, accessories | Reusable gear. Snapshot the chosen configuration when a plan is created. |
| targets | id PK, catalogue_key unique, name, object type, RA/Dec and epoch for fixed objects or ephemeris_key for moving bodies, magnitude and angular size when available | Distinguish catalogue objects from moving bodies. |
| sites / site_horizons | sites.id PK, observing point and access point as geographic points, elevation_m, access notes, hours, slope, source, verification date. Horizons reference site_id, azimuth_deg, obstruction_alt_deg and version | Shared shortlist and directional skyline. Trip-specific overrides stay private in events. |
| plans | id PK, owner_id FK, origin point, time zone, departure_after, finish_by, return deadline if supplied, travel_limit_min, observing mode, gear snapshot, status | Original request and constraints |
| plan_targets | id PK, plan_id FK, target_id FK, priority, required_min, observing technique, must_see | Requested observations. A stable ID lets an observation keep its identity across revisions. |
| condition_snapshots | id PK, site_id FK, source, forecast issue time, valid time, fetched_at, values with units, quality metadata | Immutable evidence. Separate forecast valid time from when the forecast became available. |
| site_estimates | id PK, site_id FK, reference period, method, magnitude or native raster value with units, Bortle range if supported, uncertainty, source/model version | Baseline darkness evidence, reusable across trips |
| site_options | id PK, plan_id FK, site_id FK, run_id, route/arrival/setup estimates, rank, component scores, uncertainty, reasons, estimate_id FK, evidence references | One comparison run can offer several candidates and retain the alternatives the user saw. |
| schedule_versions / schedule_slots | version.id PK, option_id FK, version number, parent version, proposed/accepted/declined/superseded, reason, created_at, evidence references. Slot has version_id FK, plan_target_id FK if applicable, kind, starts_at, ends_at, pointing and instructions | Save previews and revisions. Use slot kinds for observation, movement, setup and mount flip. |
| trips | id PK, plan_id FK, selected_option_id FK, accepted_version_id FK, state, travel_started_at, arrived_at, observing_started_at, ended_at, arrival_method | Tracks actual travel and observing. Retain location precision only as needed for the active trip. |
| trip_events | id PK, trip_id FK, client_event_id, occurred_at, received_at, event_type, plan_target_id FK if applicable, version_id FK if applicable, payload | Done, skipped, delay, obstruction, local reading, alert acknowledgment and user feedback. Stable client IDs enable offline retries. |
| observing_sessions | id PK, trip_id unique FK, started_at, ended_at, active_duration_sec, source event references | Owner’s observation record. Actual completed targets come from observation events, with active time excluding pauses. |
| session_publications | id PK, session_id unique FK, author_id FK, visibility_state, published_at, title, caption, coarse region if selected, allowed gear display fields, reviewed summary | Activity card built from an explicit allowlist. Lifecycle is published or unpublished. |
| follows | follower_id FK, followed_id FK, created_at. Composite PK on follower_id and followed_id. | Directional relation for the following feed. Self-follow is invalid. |

PK means primary key, the identity of a row. FK means foreign key, a reference to another row.

**Constraints and indexes.** Use UTC timestamps and validate end after start. Index plans by owner and creation time, trips by plan and state, snapshots by site and valid time, and sites with a spatial GiST index. Enforce unique (trip_id, client_event_id), unique (option_id, version number), and one active trip per plan. Require the selected option, accepted version, target and event to belong to the same plan as the trip. Accept a revision in a transaction checking the previous accepted version, so two devices cannot silently overwrite each other. Reject overlaps between active schedule slots for one instrument. Store enough immutable evidence to explain an old recommendation even if the catalogue changes.

**Privacy and operations.** Scope access to the user's plans, equipment, trips and history, including offline caches. Clear private cached data on sign-out. Keep provider keys on the server. Request location on demand, keep raw GPS fixes on the device by default, persist arrival time and method, and offer history deletion. Avoid including precise coordinates in routine service logs. Use provider attribution and check regional data terms and availability before the public demo.

**Community indexes and consistency.** For recent history, index plans by owner and trips by plan_id and ended_at. Filter the joined records by owner and finished state before sorting. Index publications by author, visibility, published_at and ID. Paginate feed and profile activity using a timestamp plus ID cursor. Enforce that the publication author owns the source trip, the trip is finished, and the profile is visible before publication. The server finalizes a session and its trip in one transaction. Serialize publish and disable-discovery changes on the author profile so an overlapping publish cannot survive a visibility change. Event retries and the unique trip/session and session/publication keys prevent duplicate summaries or cards.

### How a trip can explain an old recommendation

```mermaid
flowchart TD
    n0["Plan and requested targets"]
    n1["Site option"]
    n2["Evidence snapshots"]
    n3["Schedule version"]
    n4["Schedule slots"]
    n5["Trip"]
    n6["Field events"]
    n0 -->|One per candidate/run| n1
    n2 -->|Evidence used| n1
    n1 -->|Preview or revision| n3
    n3 -->|Ordered blocks| n4
    n1 -->|Selected option| n5
    n3 -->|Accepted version| n5
    n5 -->|Actual progress| n6
```

The selected option explains the site choice. A version’s parent identifies its predecessor. Field events retain what the observer actually did.

## 8. API actions and state changes

| User action | Suggested API | Result |
| --- | --- | --- |
| Open dashboard or history | GET /me/trips and GET /me/plans | Active trip, saved plans, past sessions. KPIs are a later product decision. |
| Create observation request | POST /plans | Validated draft with owner and immutable gear snapshot |
| Compare candidate sites | POST /plans/{id}/recommendations | Comparison run, ranked options, routes, windows, target coverage and preview version IDs |
| Save choice and optionally travel | POST /plans/{id}/trips with option ID, then POST /trips/{id}/events | Selected option, initial accepted schedule, one trip ID and chosen travel state |
| Report arrival, start observing, mark progress or finish | POST /trips/{id}/events with client event ID | Validated transition, current state, queued-or-recorded confirmation |
| Open live view | GET /trips/{id}/live | Accepted schedule, latest timestamped conditions, progress, warnings and pending proposal |
| Replan and decide | POST /trips/{id}/revisions, then POST /trips/{id}/revisions/{version}/decision | Proposed differences, accept or decline, version-checked update |
| Reopen a completed trip | GET /trips/{id}/summary | Actual events alongside planned slots and reasons for changes |
| Estimate darkness directly | GET /darkness with coordinates | Same estimate, source, reference period and interpretation used by site ranking |
| View or edit own profile | GET /me/profile, PATCH /me/profile | Profile fields and visibility settings |
| View own recent observing history | GET /me/sessions, GET /me/sessions/{id} | Owner-only list and detail. Dashboard gets Latest Trip from GET /me/trips and Latest Session from GET /me/sessions. |
| Find observers and open profiles | GET /observers?q=, GET /observers/{handle}, GET /observers/{handle}/activities | Discoverable profile fields and paginated published activity |
| Follow or unfollow | PUT /me/following/{handle}, DELETE /me/following/{handle} | Idempotent relationship update |
| Preview, publish or unpublish | GET /me/sessions/{id}/share-preview, PUT /me/sessions/{id}/publication, DELETE /me/sessions/{id}/publication | Owner-only preview, publish confirmed fields, revoke publication |
| Open Community or an activity | GET /feed, GET /activities/{id} | Authorized feed cards or detail. Uses the same visibility policy as profile activity. |

Trip states are planned, travelling, arrived, observing, paused, finished and cancelled. An on-site user moves directly from planned to arrived. Pause and resume preserve progress. A cancelled trip remains distinguishable from a completed observation. A saved plan can exist without a started trip. Hide actions that do not apply to the current state and enforce the same transitions on the server.

### What changes when the observer reports a problem?

```mermaid
flowchart TD
    n0["Late start, new forecast or blocked sector"]
    n1["M9 records event and affected slots"]
    n2["M8 fits remaining targets"]
    n3["Review changes"]
    n4["Accept revision"]
    n5["Decline revision"]
    n6["Pause or finish"]
    n7["Continue on active version"]
    n0 --> n1
    n1 --> n2
    n2 -->|Feasible alternative| n3
    n2 -->|Nothing fits| n6
    n3 --> n4
    n3 --> n5
    n4 -->|New version| n7
    n5 -->|Prior version with warnings| n7
```

Completed observations stay complete. A running exposure stays protected until the observer interrupts it. Declining a change keeps the old schedule and marks affected slots unusable.

## 9. Build order and acceptance tests

| Milestone | Build | Evidence that it works |
| --- | --- | --- |
| 1. End-to-end planning | One region, three reviewed sites, a small target catalogue, one pair of gear presets, sign-in, new plan, route, darkness lookup, weather and draft schedules | The same request produces different target windows by site. Each card explains its ranking. A nearer site wins when the darker site misses the priority target. |
| 2. Field execution | Select, travel or already here, arrival, setup, Flight Deck, progress and history | Start at home and also on site. Deny GPS. Resume after navigation. In each case the user can reach observing mode and complete the trip exactly once. |
| 3. Adaptive field test | Manual blocked sector, changing forecast, late arrival, revision review, offline read/write | A reported western obstruction changes only affected remaining slots. Decline and accept both work. A completed target stays complete. Offline retries add a single observation. |
| 4. Observer profiles and community | Latest trip and session, profile editing and search, preview and publish, follow and community feed | Account A publishes a completed session. Account B discovers A, follows and opens the activity. Unpublishing removes access while A can still open their private session. |
| 5. AI and ML implementation phase | Integrate the assistant with typed planning actions and evaluate CatBoost on held-out locations | Confirm assistant proposals through existing app controls. Compare brightness predictions against the mapped baseline before releasing model inference. |

**Planning test cases.** A galaxy below the local skyline is excluded. The Moon itself can be observed under a bright Moon. A long exposure never runs across a required mount flip or past its visibility window. Moving planets use time-specific positions. A user with binoculars receives no mount-flip advice. Two sites in one weather grid can still differ by terrain and background light. A future date without a forecast shows weather pending. A trip crossing midnight is shown as one observing night. Completing or cancelling a trip stops live updates.

**Demo the whole promise in one story.** A user compares two places for a faint galaxy and a planet, picks the closer place because the galaxy sets behind the other site's ridge, starts travel, arrives, and opens the dim field screen. A delay or a deliberately simulated obstruction changes the remaining schedule. The user accepts it and finishes. History shows what was planned, what changed and what was actually seen. The observer publishes the session and a second account opens it from their profile. Label simulated conditions explicitly.

**Open product decisions.** Confirm the first region and field sites, the field gear available to test, and whether background arrival while the phone is locked is required. This design assumes a foreground web app, one instrument setup per plan and one observing site per trip. The source files contain no local training dataset, measured performance, validated Bortle conversion or field-test results. The build order and sample timings above are recommendations.

## 10. A night at Chréa · from opening the app to trip history

This replay uses the supplied hackathon records for **1 December 2026**. Times below are local to Algeria (UTC+1). The data are evidence from the supplied files, not independently measured conditions or a live forecast. The observer, gear choice, reported obstruction and trip events are illustrative.

| Evidence used | Value from supplied data |
| --- | --- |
| dark_sky_sites_5000.json · SITE-0001 | Chrea Cedar Ridge (Blida), 36.4251° N, 2.8782° E, 1,520 m. Estimated Bortle 5. Listed obstruction from azimuth 75° to 140°, minimum altitude 24°. |
| deep_sky_objects_5000.csv | M42 Orion Nebula, RA 83.8221°, Dec −5.3911°, catalogue imaging duration 20 min. M31 Andromeda Galaxy, RA 10.6847°, Dec +41.2688°, catalogue imaging duration 25 min. |
| equipment_and_bortle_quiz.json · EQ-REFR | 80 mm APO refractor, 480 mm focal length, alt-az mount, 30 s slew, wind limit 28 km/h. |
| hourly_weather_lunar_ephemeris_6000.csv · REG-00 | At 20:00 UTC, clouds 0%, wind 34.9 km/h, temperature 8.9°C, dew point 6.9°C. At 21:00 UTC, clouds 11%, wind 22.2 km/h, temperature 10.6°C, dew point 3.2°C. |

**1 · The first screen.** Aimene opens the dashboard and chooses New Plan. He signs in and can select saved equipment or enter a setup. His map pin is already at Chréa. He selects “observe here,” sets 21:00 as his earliest start and 22:55 as his observing deadline, and allows 15 minutes for setup. He chooses visual observing, M42 first for 15 minutes and M31 second for 10. The target catalogue's exposure suggestions do not overwrite these visual durations.

**2 · Before he leaves the form.** The app shows the exact pin, kit, two targets and deadline. Chréa is the only candidate in this mode. M4 assigns zero driving and walking because he specifies that he is already at the setup spot. M3 attaches the site's Bortle 5 estimate to the card. The obstruction concerns a particular part of the sky, so it goes to M5 rather than becoming a penalty for every target.

**3 · The first apparently clear hour fails.** At 21:00 local the dataset gives 0% cloud, yet wind is 34.9 km/h. His refractor profile allows 28 km/h. M2 and M6 exclude observing in that hourly bucket. The dew-point spread is also only 2.0°C, so the card can explain why he should monitor condensation. At 22:00 the listed wind falls to 22.2 km/h and the spread rises to 7.4°C. The app offers a conditional start and asks him to check conditions on site. No gust measurement is supplied in these rows.

**4 · The skyline decides when Orion enters.** At 21:00 local M42 is approximately 12° high at azimuth 106°. It lies inside the mapped sector and below its 24° skyline. At 22:00 it is roughly 24° high at azimuth 117°, close enough to the boundary that rounding matters. At 23:00 it is about 34° high at azimuth 129°. M31 is already high toward the northwest around 22:00. These are approximate geometric positions calculated from the catalogue coordinates, site and UTC sidereal time. A production planner samples/refines the actual crossing and applies a configurable clearance margin.

**5 · The first schedule.** Suppose Aimene waits for the lower-wind interval before setting up. M8 reserves 22:00–22:15 for setup, then the first pointing and settling. A feasible illustrative draft gives M42 **22:16–22:31**, one minute to change targets, and M31 **22:32–22:42**. The one-minute pointing allowance includes the profile's 30-second slew. The screen says “Begin setup around 22:00 if wind has eased. Orion will have cleared the southeastern ridge by your observing slot.” The remaining 13 minutes provide slack. He accepts version 1. This stay-put result requires no route. In nearby mode the same code would first produce a draft for each reachable site, as in section 4.

**6 · Arrival and readiness.** On a driving trip, selecting a card saves the route and plan before opening navigation. Returning to the app prompts a location recheck if permission was granted. Reaching parking starts the walking step. Reaching the observing spot starts setup. Only “Ready to observe” starts the field schedule. If location is denied, inaccurate or unavailable in the background, manual buttons advance those states. At Chréa Aimene starts at the observing spot and skips the travel steps.

**7 · A late start changes what still fits.** He actually finishes setup at **22:35**. The accepted plan is now out of date. With a minute for pointing, M42 fits from **22:36 to 22:51**. Four minutes remain before the deadline, too little for M31's ten minutes and a transition. M9 shows the difference: keep the priority observation, drop M31 and finish four minutes before the deadline. He accepts version 2. If he declines, version 1 stays in history and the screen flags elapsed slots. The app never records an elapsed slot as completed.

**8 · A field report changes the choice again.** Before starting M42, he notices a tree above the mapped southeastern ridge. He reports that M42's direction is blocked for the rest of his session. The assistant asks him to confirm that scope. M8 excludes the affected window, leaves the northwest available and proposes M31. If the time is now 22:38, pointing followed by **22:39–22:49** fits. He accepts version 3, looks at Andromeda and taps Complete. A report after a completed observation would affect future slots only. If clouds covered both targets, the screen would offer waiting until a feasible window or ending the trip.

**9 · After the session.** The history screen shows two planned targets, one completed observation and the reason M42 was missed. It can replay version 1, the late-start revision and the confirmed tree report. Aimene may record whether his optics fogged and what protection he used, including “unknown.” Closing the app during an offline session keeps pending events locally for later sync. A completion, skip, or dew report contributes exactly once.

**10 · From session to activity.** Aimene sees the finished trip and observing session on My Profile. He previews an activity titled “Andromeda from the Blida region,” chooses to display the region and refractor, and publishes the card. Sara finds his profile by handle, follows him and opens the shared activity from Community. It shows **Andromeda Galaxy (M31)** as observed. Orion remains a planned target in Aimene’s private history. When Aimene unpublishes, Sara loses access to the card and Aimene retains his trip and session.

## 11. Non-functional acceptance criteria

The numeric targets below are proposed demo acceptance targets. They have not been benchmarked.

| Requirement | Demonstration or test |
| --- | --- |
| Correctness | Reject overlapping slots and negative durations. Test a target inside/outside a sector, a sector crossing north, a skyline boundary, a midnight rollover and a finish-by versus home-by request. Store UTC internally and render local time. |
| Responsiveness | With three cached sites and ten targets, aim for ranked drafts within 3 s and a cached one-site revision within 1 s at p95. Measure cold external calls separately. |
| Availability and offline use | Disconnect after accepting a plan. Reopen the saved timeline, log one completion and reconnect twice. The trip must contain one completion. Mark cached forecasts with their age. If no verified route or fresh forecast exists, identify which decision is uncertain. |
| Explainability | Every recommendation shows the priority target, usable interval and deciding difference. Every omission has a reason. Every condition shows forecast, model estimate or observer report plus time and location. |
| Privacy | Request GPS only when needed; support manual pins and arrival. Restrict plan/history access to the owner; avoid storing continuous travel traces by default. |
| Field usability | Use readable dim controls, text labels alongside colors and one-tap complete/skip. The offline screen shows last sync and the active schedule version. |
| Reproducibility | Replay the same inputs, catalogue/ephemeris version and snapshots to reproduce each draft. Keep raw regional records distinct from live forecasts and on-site observations. |
| Community authorization | With two accounts, check that drafts, private trips, unpublished activities and hidden profiles are inaccessible through direct IDs, search, feeds and profile pages. |
| Community freshness | Changes to publication visibility take effect on the next request across all community surfaces. Use private non-stored HTTP responses for community views in the MVP and refresh open views when returning to the app. |
| Consistency | Replay the offline finish event, retry publish and follow, and verify one session, one activity and one follow. Paginate without repeats when multiple activities have the same publication timestamp. |



## 12. Observer profiles, history and sharing rules

### What each screen shows

| Screen | Visible activity | Main actions |
| --- | --- | --- |
| Dashboard | Active trip, latest finished trip and latest finished observing session. An outing ended before observing can be the latest trip while the latest session still points to an earlier night. | New Plan, Resume Trip, open last trip or session |
| My Profile | Name, handle, avatar, bio, visibility, recent trips, observing sessions, published activities | Edit Profile, view private history, preview or unpublish an activity |
| Community | Recent published sessions from followed observers, newest publication first | Search observers, open an activity or author profile, unfollow |
| Other observer’s profile | Community profile fields and published sessions | Follow or unfollow, open shared activity |
| Shared activity | Title, observing date, actual duration and observed targets. Optional caption, gear display and broad region. | Open author profile |

### Trip, observing session and published activity

A **trip** records a plan execution, including departure or arrival, the accepted schedule and any revisions. An **observing session** begins when the observer starts observing, includes pauses and observation outcomes, and ends when the trip finishes. For the MVP, a trip can produce one observing session. A trip that ends before observing begins remains in trip history. A session with zero completed targets is valid and displays zero observed targets if shared. A cancelled trip remains identifiable in private history.

A **published activity** is the observer’s selected view of a finished session. The private summary shows exact timings, skipped targets and revisions. The shared version uses observed targets and recorded active duration, with an explicit preview of optional fields. A publication uses the observing date in the site’s local timezone and the feed uses its publication timestamp. Replaying a trip or editing private notes leaves an existing publication’s reviewed fields as they were until the owner edits and confirms the publication.

```mermaid
flowchart TD
    finished["Finish trip"] --> started{"Observing started?"}
    started -->|No| trip["Save private trip"]
    started -->|Yes| session["Save private trip and session"]
    session --> preview["Preview activity card"]
    preview --> publish{"Publish?"}
    publish -->|Keep private| history["My Profile and history"]
    publish -->|Confirm| activity["Community activity"]
    activity --> profile["Observer profile and following feed"]
    activity -->|Unpublish| history
```

### Visibility and data boundaries

- Profiles start private. The observer can enable discovery by other signed-in observers. A visible profile shows the handle, display name, avatar, bio and shared activities. Following a discoverable observer is immediate and controls which activities appear in the feed.
- Sessions start private. Sharing is opt-in for each finished session, with a community audience of signed-in observers in the MVP. A hidden profile suppresses its cards everywhere. Turning discovery off also unpublishes its activities, so turning it back on requires publishing them again.
- Public-facing activity data comes from an allowlist. Exact coordinates, routes, access points, live times, private notes, original plans and field event payloads are owner-only. The optional location is a broad region. The app displays the submitted caption in preview so the observer can check what they typed before publishing.
- Publish only after the finish event syncs. An offline user can still read the cached plan and log outcomes. When reconnecting, finish sync completes first and then the app can show the share preview.
- Community queries and direct activity links apply the same visibility checks. Unpublishing or deleting the source session revokes community access. Unfollowing removes the author’s cards from the following feed. Optional captions and bios render as plain text.
- Follow and unpublish actions are idempotent. On an empty feed, show observer search. If an activity disappears between opening the feed and clicking it, show “Activity unavailable” and return to the feed.

### Acceptance scenarios with two accounts

| Scenario | Expected result |
| --- | --- |
| Finish a trip without starting observation | Latest Trip updates. Latest Observing Session continues to show the previous finished session, if present. |
| Complete a session while offline and reconnect twice | One finished session appears. Sharing becomes available once synced. |
| View another observer’s private session by ID | Access is denied. The session is absent from search, feed and profile activity. |
| Publish a session with two planned targets and one completed target | The community card displays one observed target. The owner still sees both plan targets and the skip reason. |
| Find and follow an observer, then unfollow | Their published cards appear in the following feed after follow and disappear after unfollow. Their discoverable profile remains accessible. |
| Unpublish or turn off profile discovery | The observer’s authorized activity disappears from the feed, profile and direct link. My Profile still shows private history. |

## 13. AI and ML integration for the next phase

| Integration point | Input and output contract | Data boundary |
| --- | --- | --- |
| Assistant during planning and in the Flight Deck | Convert user intent to proposed typed actions, and explain recommendation or revision evidence by ID. The app validates actions and collects user confirmation where required. | The assistant receives the current viewer’s authorized context. A profile or shared activity gives it access to the same allowlisted content the viewer sees. |
| M3 baseline sky brightness | Coordinate and feature snapshot → zenith brightness estimate, units, coverage, source and model version. Serve the dated map as fallback. | Train on independently sourced quality-screened meter readings. A shared observing session is activity data. |
| M2 dew warning | Forecast available at prediction time plus equipment → estimated optics fogging risk once independently validated. Begin with the dew-point rule. | Collect explicit yes/no/unknown field reports under a separately disclosed training choice. Session completion or sharing supplies no automatic dew label. |

The optional directional cloud model remains as described in section 5. Social activity belongs to the community experience. Site ranking uses the observer’s constraints, the supplied evidence and the schedules the engine can fit.
