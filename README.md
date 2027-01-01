# FleetMinder

A native 4D desktop demonstration for a fictional municipal fleet. It connects a safety hold, interrupted route, qualified replacement, workshop job, parts issue and supervisor sign-off. **This is an incomplete demonstration, not production-ready fleet software.** The [limitations](#limitations) are material, especially for safety, security and multi-user use.

![Native 4D fleet board](docs/screenshots/runtime-fleet-board.png)

The [dark appearance](docs/screenshots/runtime-fleet-board-dark.png), [fleet search](docs/screenshots/runtime-fleet-search.png), [route cover](docs/screenshots/runtime-route-cover.png), [dispatch](docs/screenshots/runtime-dispatch.png), [service plan](docs/screenshots/runtime-service-plan.png), [service capacity](docs/screenshots/runtime-service-capacity.png), [workshop capacity](docs/screenshots/runtime-workshop-capacity.png) and [inventory](docs/screenshots/runtime-inventory.png) screens are also actual 4D runtime captures, not mockups. They use synthetic data and show an earlier iteration; the scenario was prepared programmatically rather than through recorded mouse interaction.

## What works in the demonstration

- Search persisted vehicles by asset, description or department, combining department, status and odometer-range filters; open vehicle details or dispatch from the results. Assign available vehicles to qualified drivers, recording task, department and shift. The board flags recorded inspection blocks rather than displaying those vehicles as available.
- Report a critical defect: the vehicle is held, the active route is interrupted, and a job and three mandatory tasks are created in a transaction. Dispatch can link a qualified replacement to the interrupted route and prevent duplicate cover.
- Record daily checks with an optional attachment reference and both odometer and operating hours; critical outcomes hold the vehicle and create a job, including when another critical defect is already open. Minor concerns can be resolved with a demo supervisor's note.
- Record task outcomes, book, cancel or reschedule a suitable mechanic and bay for one day, and maintain reasoned completion estimates independently of bookings. Receive stock, reserve it for a job, issue or cancel reservations, and issue unreserved parts directly from a movement ledger. Make supervisor-audited stock adjustments and record labour and subcontract costs. Each issued part records a unit-cost snapshot; the paginated work order includes tasks, outcomes, reservations, recorded costs and any release. Release requires completed tasks, no outstanding part reservations, passing inspection gates and demo supervisor sign-off.
- Calculate service due dates, kilometres and engine hours from verified service records and editable intervals. A preventive plan creates a workshop job with mandatory tasks; it can be revised, cancelled with a reason, and optionally allocated a suitable mechanic, bay and reserved parts. Starting service takes an available vehicle out of duty; parts can then be issued and recorded. A supervisor verifies completion after tasks, part reservations and inspection gates are resolved. Retain meter history and authorised correction records. Register inspection deadlines independently of results; failed or overdue recorded inspections and overdue registered deadlines block dispatch and release.
- Store versioned ownership, specification and warranty details. Record petrol, diesel or electric charging transactions and calculate energy spend per kilometre or operating hour between the first and last readings; view recorded energy, workshop and parts spending and downtime. Native PDFs include a fleet register with per-vehicle status and service due information, a vehicle dossier with profile, costs, assignments and recorded critical-defect hold periods, and a detailed workshop work order.
- Administer demonstration OS-user roles with a recorded reason and last-supervisor protection. This is not a secure production identity or authorization system.
- Use a guided scenario, light/dark appearance and an Open-Meteo road-weather panel. The native application is the primary interface; the Astro site is supplementary.

## Open the project

The project was developed and tested with **4D 21.3 LTS build 100719 on macOS**. Install a compatible 4D development environment, open `Project/FleetMinder.4DProject` in **interpreted** mode, and create a new, empty data file when prompted. On first startup, 32 synthetic vehicles, 12 drivers and related demonstration data are created. The first operating-system user to initialise the database becomes its demo supervisor. Do not use real or sensitive data.

For the tested macOS installation, from the repository root:

```sh
mkdir -p Data
open -n -a '/Applications/4D 21.3 LTS (100719)/4D.app' --args \
  --project "$PWD/Project/FleetMinder.4DProject" \
  --opening-mode=interpreted --data "$PWD/Data/FleetMinder.4DD" --create-data
```

For an existing data file, omit `--create-data`. If 4D is installed elsewhere, adjust the application path. Data and generated preferences are Git-ignored. Startup never intentionally resets existing records; the seed does not migrate or repair an older data file. Create a fresh file for the current schema and demonstration.

## Walkthrough

On a fresh database, choose **Walkthrough** in the fleet board for the in-app instructions. Assign `WB-101` and qualified driver Alex Morgan to North collection, Waste department and Morning shift. Refresh and select `WB-101`, choose **Record daily check**, select Alex, and enter outcome `Critical`, a brake-defect note and both current meter readings. Recording the check applies the safety hold and interrupts the route. Open **Interrupted routes**, select the route and choose **Cover selected**; choose `WB-102`, then Alex, and assign the prefilled task. Refresh the interruption list to see the linked cover. Open **Workshop jobs**, book a suitable bay and mechanic, issue parts and record the required repair and inspection task outcomes. Enter a sign-off note and release the job as the initial demo supervisor; refresh the fleet board.

The **Service planner** shows maintenance due calculations and offers preventive service planning, verified service entry, interval changes, meter updates and corrections, vehicle details, inspection recording, deadline registration and an inspection calendar. Select a vehicle and choose **Plan service**, enter a date and reason, then choose **Reserve capacity** to book a bay and General-skilled mechanic; refresh the planner to see the date. A plan alone neither reserves capacity nor takes the vehicle out of duty. Select its General-skilled job in **Workshop jobs** to reserve parts; the parts window lists active reservations and provides explicit issue or cancellation actions. When the vehicle is available, choose **Start service** in the plan, complete its mandatory tasks and issue or cancel its reserved parts, then record verified service from the planner. **Start new operation** in the parts window intentionally creates fresh request IDs for another direct issue or reservation; retries before that use the same IDs. Deadlines must be entered explicitly; unknown requirements remain unknown and the calendar does not establish legal compliance. **Reports** provides minor-concern resolution, demo role administration and native PDFs; sample outputs are [work order](docs/sample-work-order.pdf), [fleet status](docs/sample-fleet-status.pdf), and [vehicle dossier](docs/sample-vehicle-dossier.pdf). Output files are not overwritten.

## Reproduce the checks

These are real 4D language methods, not a replacement for GUI interaction tests. The following macOS commands compile the project and run the acceptance sequence against a **new, unused** file. Use a different filename on every run. `tool4d` can exit successfully despite a method error, so inspect the generated JSON and verify its timestamp after each run.

```sh
TOOL='/Applications/4D 21.3 LTS (100719)/tool4d.app/Contents/MacOS/tool4d'
PROJECT="$PWD/Project/FleetMinder.4DProject"
DATAFILE="$PWD/Data/Acceptance-fresh.4DD"
mkdir -p Data
"$TOOL" --project "$PROJECT" --opening-mode=interpreted \
  --startup-method=COMPILE_Check --dataless --skip-onstartup
"$TOOL" --project "$PROJECT" --opening-mode=interpreted \
  --startup-method=TEST_Run --data "$DATAFILE" --create-data --skip-onstartup
for method in TEST_Reopen TEST_Documents TEST_Release TEST_ReopenRelease; do
  "$TOOL" --project "$PROJECT" --opening-mode=interpreted \
    --startup-method="$method" --data "$DATAFILE" --skip-onstartup
done
```

Inspect `compile.json`, `test-report.json`, `reopen-report.json`, `document-report.json`, `release-report.json` and `reopen-release-report.json`; every check must be `passed: true`. `TEST_Preferences` and `TEST_Weather` are additional startup methods. For an uncached HTTP test, use a fresh settings directory or wait for the cache to expire; the weather method reports whether its result is current or cached. Never delete someone else's settings.

Additional scenarios each require a **different fresh** data file:

```sh
for pair in 'TEST_Inspection inspection' 'TEST_Stock stock' \
  'TEST_MeterCorrection meter' 'TEST_DailyCheck daily' \
  'TEST_JobCosts costs' 'TEST_Energy energy' \
  'TEST_ScheduleChanges schedule' 'TEST_ServicePlanning service' \
  'TEST_ServiceCapacity capacity' 'TEST_Roles roles' \
  'TEST_MultipleDefects multi' 'TEST_WorkOrderDetail work-order'; do
  set -- $pair
  "$TOOL" --project "$PROJECT" --opening-mode=interpreted \
    --startup-method="$1" --data "$PWD/Data/Check-$2-fresh.4DD" \
    --create-data --skip-onstartup
done
for pair in 'TEST_InspectionReopen inspection' 'TEST_StockReopen stock' 'TEST_DailyCheckReopen daily' \
  'TEST_EnergyReopen energy' 'TEST_ScheduleReopen schedule' 'TEST_ServicePlanningReopen service' \
  'TEST_ServiceCapacityReopen capacity' \
  'TEST_MultipleDefectsReopen multi'; do
  set -- $pair
  "$TOOL" --project "$PROJECT" --opening-mode=interpreted \
    --startup-method="$1" --data "$PWD/Data/Check-$2-fresh.4DD" --skip-onstartup
done
"$TOOL" --project "$PROJECT" --opening-mode=interpreted \
  --startup-method=TEST_InspectionDocuments \
  --data "$PWD/Data/Check-inspection-fresh.4DD" --skip-onstartup
```

`TEST_InspectionDocuments` adds an overdue requirement to the inspection test file after its restart checks. Inspect the corresponding `*-report.json` files and timestamps. The preserved [evidence](docs/evidence/) records a successful 4D compile, 92 fresh workflow checks, 17 pre-release reopen checks, eight PDF checks before and after release, 18 release checks and six post-release reopen checks. The independent inspection/search, stock, meter correction, daily-check, job-cost, energy, scheduling, service planning, service capacity, role and multiple-defect scenarios passed 32, 21, 8, 15, 15, 18, 17, 57, 18, 9 and 20 checks respectively; inspection reopen passed two, stock reopen passed four, daily-check and energy reopen passed three each, scheduling reopen passed two, service-planning reopen passed six, service-capacity reopen passed three, and multiple-defect reopen passed three. Four inspection-document checks passed; the generated PDFs were inspected for the blocked vehicle and its registered deadline. A preventive work order was inspected for its description and 300p parts total. The work-order detail scenario passed 20 checks; text extracted from its 15-page PDF retained all 12 long task outcomes, including CJK characters, and showed the parts, labour and missing-cost warning. Fleet, dossier and released work-order PDF text was also checked for representative persisted records; dossier text was checked with the hold both open and released. Six preference checks passed in a separate earlier run. A real uncached Open-Meteo request and subsequent cache read succeeded; the source and retrieval timestamp are recorded in the weather report. A deliberate rollback test emits `Force transaction rollback`, which is expected. PDF output was rendered by 4D; the screenshots were captured from the full 4D application. macOS denied the available automation process accessibility access, so the button-by-button GUI scenario was **not** automated or verified. Windows and concurrent multi-user operation were not tested.

## External data and site

The optional weather panel uses 4D's HTTP client with Open-Meteo's free forecast API, using explicitly labelled London demonstration coordinates. Responses are validated and cached for 15 minutes with provenance and retrieval time; on failure the app reports the error or uses a valid cached response. Fleet operations do not require the service. See [Open-Meteo](https://open-meteo.com/) for its current terms.

The original illustration and actual screenshots appear in the supplementary [FleetMinder site](https://miyako.github.io/4d-demo-fleetminder-ai/). Build it with `npm ci --prefix site && npm run build --prefix site`; output is in `site/dist/`. The [printable brochure](docs/FleetMinder-brochure.pdf) is also in `site/public/`. The site is published with GitHub Pages; its home page, brochure page and linked assets were verified live. The `github-pages` environment permits deployments from `main` only.

## Limitations

- The demo's OS-user role mapping is not production identity or secure authentication, and roles are not enforced for every operation. Complete access controls, audit coverage, backup/recovery, privacy, deployment hardening and real multi-user contention testing are missing.
- Registered overdue inspection deadlines and recorded failed or overdue results block new dispatch and release. A newly recorded latest failure applies a safety hold and opens a job, including for a vehicle already held. Overdue deadlines do not automatically interrupt active assignments. Requirements must be entered manually; unrecorded types are unknown, and the calendar is not a statutory rules engine. A job's roadworthiness task is not a complete inspection workflow.
- Daily-check attachments are references only; uploading, storing and viewing photographs is not implemented. An open critical defect with the same description is treated as a duplicate even if its reading differs. Stock valuation, total operating costs, future booking/shift planning, historical document issuance, richer reporting and other brief requirements remain incomplete.
- Capacity is one-day booking only. Preventive service requires an explicit start; outstanding part reservations must be issued or cancelled before completion or plan cancellation. Fuel and charging costs per kilometre or operating hour assume all relevant purchases were entered, exclude the first purchase and are unavailable across a meter correction; they are not total operating cost or fuel economy. Each purchase captures the latest recorded operating hours, so users must update the hour meter before recording a purchase. Hourly rates are unavailable when a purchase lacks an hour snapshot. Recorded cost summaries include entered energy, labour, subcontract and issued-part costs only, not all operating costs; they refuse a total if a consumed part has no cost snapshot. Issued unit costs are manually entered rather than calculated from stock valuation. Downtime merges overlapping critical-defect holds at day granularity; same-day separate holds cannot be distinguished and non-defect downtime is not captured.
- Native GUI actions, screen-reader/keyboard accessibility, printing on other configurations, and Windows appearance were not verified. Do not use the demonstration to make real safety or regulatory decisions.

The intended domain and design tradeoffs are described in [docs/domain-model.md](docs/domain-model.md).

## Work and usage measurement

Snapshot at **2027-01-01 07:36:49 UTC**: this implementation session began at 05:06:55 UTC, approximately **2 hours 29 minutes 54 seconds elapsed**. The local session usage ledger recorded **965 model calls**, **130,889,220 input tokens**, **517,722 output tokens**, **129,278,580 cache-read tokens**, **1,606,891 cache-write tokens**, and **7,517,131 ms aggregate API duration** for `gpt-6.1-terra`. Cache figures may overlap input and must not be added to it. API duration is summed request duration, not elapsed or human work time; wall time includes waiting and does not measure active effort. This is a point-in-time snapshot of this session only, excludes later work and any coordinator/other-session usage, and is not a billing statement.
