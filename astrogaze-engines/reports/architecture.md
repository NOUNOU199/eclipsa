# Implementation plan and architecture

Work is confined to `astrogaze-engines/`. The sibling system design Edition 4 (4 December 2026) was read before implementation, especially sections 2–4, 5, 9 and the Aimene observing journey. It names four observing profiles but does not provide a complete authoritative preset table; the four techniques are retained without inventing fixed equipment configurations. No Lina-named example was found: the requested Lina demonstration adapts the document's nearer-site/closing-window example with explicitly synthetic inputs.

1. Record Git and existing-file hashes; inspect model contracts and installed dependencies.
2. Create an isolated environment, shared validated contracts and provider protocols.
3. Implement offline astronomy and geographic journey constraints independently.
4. Wrap the actual existing models read-only; implement a one-site deterministic scheduler and revision service.
5. Orchestrate and rank whole schedules, with hard feasibility before scoring.
6. Execute independent scientific references, critical tests, a module-calling notebook, and the labelled demo. Verify preservation.

Dependency direction: contracts → provider adapters / astronomy / geography → single-site observation planning → site selection. The planner never imports or calls site selection. The four engines are independent Python services and CLI commands. No web server, frontend, tracking, training, third ML model, or dataset collection is introduced.

UTC and explicit units cross every boundary. Astronomy owns Moon geometry; baseline darkness remains unchanged by moonrise; planning owns target suitability; site selection compares returned schedule quality rather than penalizing raw conditions again. Missing evidence never becomes a favorable measurement. Unknown access can produce a labelled provisional alternative; known closed/private sites fail before astronomy. A missing remote route is a hard blocker; staying at the same position has a genuine zero journey.

Available observing windows are alternative sessions/dates. Each site's journey is evaluated per session. Ranking chooses one site and session; it does not schedule a multi-night expedition. Existing source and data files are preserved, not copied. Legacy adapters run with `-B` in the existing interpreter so their `src` packages and dependency versions cannot collide with the engine package or create bytecode in the model projects.
