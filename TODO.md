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
- [ ] Additional classification -- "screened" when it's just applied -> rejected immediately. That's a simple sql query on top of existing data, probably just a view no need to actually write new cols.
- [ ] Chart: funnel diagram 
  - of the applications, how many get some response (OA received, interview received, etc.)
  - how many do I get interviews for (i.e., skipped OA)
  - how many do I pass interviews for and receive an offer?
  - how many do I accept offer?
  - [ ] Chart: Sankey diagrams: 
    - applied
    - responded to by company 
      - by this point, either I get ghosted
      - or resume screened (direct reject)
      - or I receive an OA 
      - or I receive an interview 
    - move to interview stage 
      - sometimes this skips the OA part but in general this means I passed the OA 
      - this is also where I often withdraw, though withdraw is always a state I can go to 
    - pass interview stage and receive offer 
      - accept, reject, withdraw
  - SwiftUI Native Sankey Diagrams: https://github.com/maxhumber/Sankey  
    - would need to add to the third party opens ource software and attributions


## Exporting all User Data
Export everything as one Zip File and ingest everything as one zip file (needs to include EVERYTHING include dangling notes and My Saved SQL queries.)

# Future Features Under Consideration
Do not implement yet 

- [ ] Handling Images
- [ ] Visual Sugar: Logos for every company

## Handling Images 
I don't necessarily want to save the screenshots, just the raw data stored in a table somewhere (like what Maccy does) would be good.
