# Data contracts and algorithm policy

Pydantic v2 models in `contracts/models.py` validate all service boundaries. `extra=forbid`, finite numbers, bounds, positive durations and explicit timezone offsets prevent silent schema mismatches. Physical booleans are rejected rather than accepted as 0/1 measurements. Schema exports are generated in `reports/schemas/`.

| Domain | Contracts |
| --- | --- |
| Request | PlanRequest, Origin, TimeWindow, TravelConstraints, RankingPolicy, ConditionsPolicy |
| Targets | TargetRequest, TargetDefinition, TargetCategory, EphemerisSample |
| Observer/equipment | ObserverProfile, ObservingTechnique, EquipmentProfile |
| Geography | SiteCandidate, RouteEstimate, HorizonProfile, HorizonPoint, GeographicSite, GeographicCandidates |
| Astronomy | AstronomyPoint, AstronomyResult |
| Environment | WeatherSnapshot, DarknessEstimate, ConditionAssessment, ConditionRisks, ConditionRisk, ConditionDataQuality, IndependentAtmosphericFactors |
| Evidence | EvidenceProvenance, QualityFlag |
| Plans | ObservationSlot, SiteScheduleDraft, RankedSitePlan, BestObservationPlan, PlanRevision |

Times normalize to UTC. Naive datetimes are rejected. IANA site time zones produce local labels with explicit offsets, including DST transitions. Nonexistent ZoneInfo wall times are rejected; repeated wall times require an explicit offset/fold. Durations/distances/angles have units in field names. All array elements and nested condition assessments are validated, not opaque dictionaries. The sole opaque domain payload deliberately preserves Model 1's existing boundary without rewriting that external contract; numeric scoring components and Model 2's variable threshold map remain typed numeric maps.

Evidence records source, method, issue time when known, valid period when known, retrieval time, units, quality, algorithm/model version, limitations and synthetic status. Unknown issue/valid times are null, not invented. Quality values: VALID, PARTIAL, STALE, UNKNOWN, OUT_OF_DOMAIN, UNAVAILABLE, EXPERIMENTAL. VALID means evidence accepted under the supplied contract, not validated model accuracy. External provider freshness is a declared input; the package does not manufacture forecast issuance or certify access.

Travel drive limits apply separately to **each directed leg**. Walking distance is each one-way parking-to-site leg; both walks enter full-trip time. Setup/packing use the maximum of travel and equipment declarations (the same operation is not charged twice). Dark adaptation is additional conservative time. Travel buffer applies each way except at the actual observing location. Available windows are alternate sessions; a full journey is computed for each site/session. Opening hours also reserve setup and departure packing/walk. Unknown opening hours/access are explicitly provisional. Caller-supplied origin coordinates must identify the observer's actual position.

## Target and schedule quality, version scheduler-0.1

Evidence reliability is a policy factor, not a statistical confidence: VALID 1, PARTIAL 0.5, EXPERIMENTAL 0.25; UNKNOWN, UNAVAILABLE, STALE and OUT_OF_DOMAIN 0. Missing measurements contribute zero. Individual known hazards still block slots when other fields are missing. Hourly intervals are half-open; exact forecast discontinuities are included in validation. Evidence retrieved after the request's as-of time is not used for suitability.

Atmosphere = reliability × (0.30 cloud + 0.20 sustained wind + 0.10 dew + 0.10 precipitation + 0.10 temperature + 0.10 measured seeing + 0.10 measured transparency). Component policies are inspectable in `observation_planning/constraints.py`; full unchanged Model 2 assessments and raw snapshots remain in the schedule output. Humidity is reported independently and is not converted into seeing or transparency. Aerosol optical depth is reported, not converted to an undocumented wavelength-dependent transparency or counted again on top of measured transparency. The default gust blocker is an independently configurable `ConditionsPolicy.wind_gust_high_mps = 30/3.6`; equality blocks. Instrument-specific maximum wind/gust values remain additional constraints. Positive precipitation blocks exposed observations under the initial policy.

For deep-sky targets: quality = 0.35 geometry + 0.20 baseline darkness + 0.35 atmosphere + 0.10 equipment. For other categories: 0.55 geometry + 0.35 atmosphere + 0.10 equipment. Geometry includes altitude and, for accepted deep-sky targets, one Moon/altitude/separation factor. Baseline artificial-light proxy is never altered by moonrise. No atmospheric or Moon factor is added again by site comparison. These weights are engineering choices with no calibration or promised observing-success rate. Unknown equipment lowers its component or blocks an incompatible mode. A darkness minimum cannot be established from UNKNOWN/EXPERIMENTAL evidence and is flagged unverified.

Schedule quality weights slots by actual on-target minutes. Slots distinguish transition, wall-clock duration, on-target duration, and exposure segments around a configured flip. Segment durations must sum correctly, cannot overlap, and must remain inside the slot. Expected slots including transitions must fit an available interval. Completed/in-progress records retain actual historical boundaries during replanning. Completed target records survive target removal, and in-progress exposures are protected unless explicitly interrupted; new hazards are warned about rather than silently rewriting the running exposure. Replanning can replace the site, evidence, equipment and target inputs, but the caller must supply valid arrival/setup for a changed position.

## Site ranking, version balanced-0.1

Hard blockers always override scores. REQUIRE_ALL rejects missing must-see targets; BEST_EFFORT ranks their completion first. After must-see completion and priority-weighted target coverage, comparison uses duration-weighted schedule quality, useful on-target time, travel/access, evidence, and stable site ID/session time. Displayed numeric summary: `0.60 quality + 0.25 travel_accessibility + 0.15 evidence_quality`, configurable weights summing to one. This summary is subordinate to the explicit lexicographic order, so a higher displayed score cannot override a missing must-see target.

`travel_accessibility = 0.7 / (1 + round_trip_route_minutes/60 + 2*one_way_walk_km) + 0.3*verified_access`. Verified-access contribution is zero if access, opening hours or site evidence are unverified. No absolute travel-radius cutoff exists; hard user limits decide feasibility. Route/provider accuracy remains unvalidated. Schedule evidence quality averages available measurement reliability and baseline evidence reliability, without assigning a probability. The selector uses 0.6 times that schedule evidence plus 0.4 times geographic evidence (mean of route provenance, site provenance, supplied horizon reliability/confidence, and known elevation). Missing horizon, elevation or route provenance receives zero evidence credit. The actual ConditionsPolicy is saved in every draft. Unknown information never receives a favorable default.
