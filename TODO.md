# Features Left
- [x] Cleanup: Remove the Notes Dump on dashboard. Apple notes is sufficient for this, unless I get Jobz to work on my iPhone too. Wouldn't want to publish to app store yet to be honest.
- [ ] Maybe Cleanup: Scratchpad and Quickadd are very similar things.
- [x] Improvement: on summary timeline that's the best way to pick what events to edit, but the tab that pops up for me to edit the event and notes doesn't resize accordingly. Need to be a bit cleaner there.
- [x] Cleanup: I thought I would use the musings more but it's not really useful. Any ramblings go into my voice memos or apple notes.
- [x] Summary Tab sorts by last updated and also highlights active applications
- [x] Extend Feature: Add explicit terminal outcomes to the application timeline.
  - [x] Add `Withdrawn` and `Declined` ledger event types. Use `Withdrawn` when ending an application before accepting an offer, and `Declined` when turning down an offer; keep `Rejection` for an employer decision.
  - [x] Add matching `Withdrawn` and `Declined` application statuses, colors, filters, and dashboard breakdown entries.
  - [x] Treat `Offered` as active while a decision is pending. Treat `Accepted`, `Declined`, `Withdrawn`, `Rejected`, and derived `Ghosted` as inactive.
  - [x] Migrate `application_status_view` so the most recent explicit terminal event wins. A terminal event remains authoritative over later notes/updates, while a later terminal event can correct the outcome.
  - [x] Preserve the existing active-stage derivation (`Offered`, `Interviewing`, `Pending`) and only derive `Ghosted` when no explicit terminal event exists.
  - [x] Add tests for status activity and status derivation, including withdrawal at any stage, declining after an offer, employer rejection after an offer, and the latest terminal event winning.
- [x] Chart: Application journey Sankey diagram
  - [x] Derive `Screened` analytically rather than storing it: classify an employer `Rejection` as screened only when no qualifying response/progress event occurred before it (`Assessment Received`, `Online Assessment`, `Chat`, `Interview`, or `Offer`). Keep the application's final status as `Rejected`.
  - [x] Fetch ordered ledger history and derived application status in `MetricsService`, with no new application or ledger columns.
  - [x] Normalize each application into one acyclic canonical path that never double-counts it: `Applied` → `Responded` → optional `Online Assessment` → optional `Interview` → optional `Offer` → terminal outcome.
  - [x] Allow legitimate stage skips, including direct interview and direct offer paths. Treat `Assessment Received` and `Online Assessment` as reaching the Online Assessment stage; use `Chat` as a company response without inventing a later stage.
  - [x] Route early outcomes from the furthest stage actually reached: `Screened`, `Ghosted`, `Rejected`, and `Withdrawn`; route offer decisions to `Accepted`, `Declined`, `Withdrawn`, or `Rejected`.
  - [x] Leave active applications at their furthest reached stage so the chart accounts for in-progress flow without pretending it has an outcome.
  - [x] Aggregate identical transitions into positive-valued Sankey links, include only referenced nodes, and use stable unique node IDs so the bundled Sankey layout remains a directed acyclic graph.
  - [x] Replace the Dashboard status bar chart with `ApplicationJourneySankeyChart`, using semantic stage/outcome colors, a wide responsive layout, gradient links, and node selection highlighting.
  - [x] Add unit tests for screened rejection, post-response rejection, skipped OA, assessment-to-interview, withdrawal at multiple stages, ghosting, offer outcomes, active paths, link aggregation, and conservation of one application per path.
  - [x] Confirm the bundled Sankey dependency is covered in `ACKNOWLEDGEMENTS.md` and the in-app About & Licenses view; add attribution if missing.
- [ ] Chart: funnel diagram
  - of the applications, how many get some response (OA received, interview received, etc.)
  - how many do I get interviews for (i.e., skipped OA)
  - how many do I pass interviews for and receive an offer?
  - how many do I accept offer?


## Exporting all User Data
Export everything as one Zip File and ingest everything as one zip file (needs to include EVERYTHING include dangling notes and My Saved SQL queries.)

# Future Features Under Consideration
Do not implement yet 

- [ ] Handling Images
- [ ] Visual Sugar: Logos for every company

## Handling Images 
I don't necessarily want to save the screenshots, just the raw data stored in a table somewhere (like what Maccy does) would be good.
