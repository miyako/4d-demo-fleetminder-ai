# FleetMinder

A native 4D desktop demonstration for a fictional municipal fleet. It connects a safety hold, interrupted route, qualified replacement, workshop job, parts issue and supervisor sign-off. **This is an incomplete demonstration, not production-ready fleet software.** The [limitations](#limitations) are material, especially for safety, security and multi-user use.

![Native 4D fleet board](docs/screenshots/runtime-fleet-board.png)

The [dark appearance](docs/screenshots/runtime-fleet-board-dark.png) and [workshop capacity screen](docs/screenshots/runtime-workshop-capacity.png) are also actual 4D runtime captures, not mockups. They use synthetic data; the scenario was prepared programmatically rather than through recorded mouse interaction.

## What works in the demonstration

- Search persisted vehicles by asset, description or department; register vehicles and assign available vehicles to qualified drivers.
- Report a critical defect: the vehicle is held, the active route is interrupted, and a job and three mandatory tasks are created in a transaction. Dispatch can assign a qualified replacement.
- Record task outcomes, book a suitable mechanic and bay for one day, issue stock from a movement ledger, and record a demo supervisor's release only after mandatory tasks and the other open-job/critical-defect checks pass.
- Calculate service due dates, kilometres and engine hours from verified service records and class intervals. Record increasing meter readings and retain source history. Record inspection outcomes and view the latest per-vehicle/type on a simple due-date list.
- Record petrol/diesel transactions and calculate spend per kilometre between the first and last fuel readings; view downtime; export a work order, fleet status report or vehicle dossier as a native PDF.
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

On a fresh database, choose **Walkthrough** in the fleet board for the in-app instructions. Assign `WB-101` and qualified driver Alex Morgan to North collection. Select that vehicle, enter a brake defect and a current odometer, then apply the safety hold. Open **Interrupted routes** and assign `WB-102` and Alex to cover the route. Open **Workshop jobs**, book a suitable bay and mechanic, issue parts and record the required repair and inspection task outcomes. Enter a sign-off note and release the job as the initial demo supervisor; refresh the fleet board.

The **Service planner** shows maintenance due calculations and offers verified service entry, meter updates, inspection recording and a simple inspection calendar. The calendar displays only recorded inspection types; it does not establish that an asset is legally compliant. **Reports** produces native PDFs; sample outputs are [work order](docs/sample-work-order.pdf), [fleet status](docs/sample-fleet-status.pdf), and [vehicle dossier](docs/sample-vehicle-dossier.pdf). Output files are not overwritten.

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

The preserved [evidence](docs/evidence/) records a successful 4D compile, 74 fresh workflow checks, 11 pre-release reopen checks, five PDF checks, 18 release checks and six post-release reopen checks. Six preference checks passed in a separate run. A real uncached Open-Meteo request and subsequent cache read succeeded; the source and retrieval timestamp are recorded in the weather report. A deliberate rollback test emits `Force transaction rollback`, which is expected. PDF output was rendered by 4D; the screenshots were captured from the full 4D application. macOS denied the available automation process accessibility access, so the button-by-button GUI scenario was **not** automated or verified. Windows and concurrent multi-user operation were not tested.

## External data and site

The optional weather panel uses 4D's HTTP client with Open-Meteo's free forecast API, using explicitly labelled London demonstration coordinates. Responses are validated and cached for 15 minutes with provenance and retrieval time; on failure the app reports the error or uses a valid cached response. Fleet operations do not require the service. See [Open-Meteo](https://open-meteo.com/) for its current terms.

The original illustration and actual screenshots appear in the supplementary Astro site. Build it with `npm ci --prefix site && npm run build --prefix site`; output is in `site/dist/`. The [printable brochure](docs/FleetMinder-brochure.pdf) is also in `site/public/`. **The site has not been published:** the request was to publish upon completion, and the full assignment remains incomplete.

## Limitations

- The demo's initial OS-user supervisor grant is not production identity, secure authentication or role administration. Access controls, audit coverage, backup/recovery, privacy, deployment hardening and real multi-user contention testing are missing.
- Failed or overdue statutory inspections do **not** automatically hold a vehicle or block dispatch; the calendar contains only recorded inspection types and has no statutory rules engine. The workshop's mandatory roadworthiness task is a task outcome, not a complete inspection workflow.
- Ownership, detailed specifications, warranties, daily checks, photos/attachment management, non-critical defect workflows, editable maintenance intervals, authorised meter corrections, inventory receiving/corrections, labour and subcontract costs, electricity transactions, richer scheduling, historical document issuance, advanced search/reporting and several other brief requirements remain incomplete.
- The meter history covers seeded openings and new manual, fuel and critical-defect entries; authorised correction and complete audit trails are not implemented. Inspection entries do not automatically create a safety hold.
- Capacity is one-day booking only, with no rescheduling/cancellation interface. Fuel cost per kilometre assumes all relevant purchases were entered and excludes the first purchase; it is not total operating cost or fuel economy. Downtime is based on recorded hold dates.
- Native GUI actions, screen-reader/keyboard accessibility, printing on other configurations, and Windows appearance were not verified. Do not use the demonstration to make real safety or regulatory decisions.

The intended domain and design tradeoffs are described in [docs/domain-model.md](docs/domain-model.md).

## Work and usage measurement

Snapshot at **2027-01-01 05:57:32 UTC**: this implementation session began at 05:06:55 UTC, approximately **50 minutes 37 seconds elapsed**. The local session usage ledger recorded **291 model calls**, **37,375,278 input tokens**, **177,211 output tokens**, **36,917,995 cache-read tokens**, **455,844 cache-write tokens**, and **2,561,070 ms aggregate API duration** for `gpt-6.1-terra`. Cache figures may overlap input and must not be added to it. API duration is summed request duration, not elapsed or human work time; wall time includes waiting and does not measure active effort. This is a point-in-time snapshot of this session only, excludes later work and any coordinator/other-session usage, and is not a billing statement.
