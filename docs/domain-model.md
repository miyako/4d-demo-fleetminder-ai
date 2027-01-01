# FleetMinder domain and design

## Work and responsibilities

Westborough's driver reports a defect and a meter reading; a dispatcher
keeps services covered; a workshop supervisor plans and authorises repairs;
mechanics record work; a fleet manager reviews safety, compliance and cost.
Department administrators need the assignment history for their services.

## Domain model

The target model is deliberately independent of screens:

- **Vehicle** is an identifiable asset, owned by a department, with a usage
  class, qualification requirement, maintenance intervals and statutory dates.
- **MeterReading** belongs to a vehicle and records the source, time and
  reading. Corrections are separate, authorised records, not overwrites.
- **Defect** belongs to a vehicle and records reporter, severity, description,
  reading and status. An open critical defect creates a safety hold.
- **Job** belongs to a vehicle, optionally originates from a defect, and has
  mandatory tasks, labour, inspections, allocations and a release decision.
- **Assignment** connects a vehicle, driver, department, operational task and
  time interval. Overlapping allocations and unmet qualifications are rejected.
- **Part** has stock movements, reservations and issues. Availability is
  receipts minus issues and active reservations; corrections are movements.
- **ServiceRecord**, **Inspection**, **FuelTransaction**, **AuditEvent** and
  **DocumentIssue** retain historical facts and provenance. Financial issue
  documents snapshot prices and descriptions at issue time; current master
  data must not rewrite them.

Vehicle, defect and job state transitions must be atomic. A critical defect
must block assignment immediately. Releasing a vehicle requires all critical
defects resolved, mandatory job tasks and inspections complete, and an
authorised sign-off. Meter readings do not decrease without an explicit
authorised correction. Due status is derived from the last verified service,
intervals and current usage. Cost and downtime are calculated from historical
transactions and hold intervals, not a mutable summary.

## Interaction concepts

1. **Control room**: a compact exception-led status board, with vehicle
   selection and contextual repair and dispatch actions. A visible safety
   state travels with each vehicle.
2. **Asset atlas**: a map-first visual fleet with geographically grouped
   vehicles, expanding to timelines and individual records.

The control room is preferable: the primary task is operational triage, and
the brief does not supply reliable geographic positions. It remains usable
without a network service and makes the safety hold explicit.

## Transaction and concurrency boundary

The desktop application uses ORDA transactions. Each multi-record command
must re-read and validate current state, detect save conflicts, and roll back
all writes on any failure. A successful response follows transaction commit,
not an individual entity save. Operation IDs are needed for idempotent retry.
Single-user testing does not establish multi-user concurrency safety; actual
client/server contention must be tested separately before deployment.

This document describes the intended complete model; the repository README
identifies which parts have actually been implemented and verified.

## Implemented boundary

The current native schema contains vehicles, defects, jobs, drivers,
assignments, parts, reservations, stock movements, receipts and adjustments, service
records, job tasks and costs, part-issue cost snapshots, fuel and charging events, demo user roles and
role events, release events, bays, mechanics, bookings and booking events,
meter events, vehicle profiles, daily checks, inspections, inspection
requirements and interval events. The 4D service classes separate
commands and calculations from form methods. Meter events retain snapshots
of both counters because the source event records the readings observed
together; the vehicle stores current readings for operational checks.
Daily checks capture both counters. A critical result commits the check,
meter history, safety hold, workshop job and any route interruption together.
The fleet report and vehicle dossier use the same inspection-aware display
status as the board, so an otherwise available vehicle with a known overdue
inspection is counted separately rather than represented as dispatchable.
Preventive service plans snapshot the verified-service baseline and its
due date, distance and hour thresholds. Revisions supersede rather than erase
the prior plan; cancellation records a reason and actor. A later verified
service completes an active plan atomically after work starts and its mandatory
tasks and inspection gates are complete; a backdated service does not complete
the plan. A plan creates a defect-free workshop job, and revisions retain that
job. Starting work explicitly takes an available vehicle out of duty; safety
holds remain in force when critical repairs overlap. Parts can be reserved
before work starts and issued afterward; active reservations must be issued
or cancelled before closing the job or cancelling its plan. Reservation
and issue retries retain their operation identity and stock availability.
A plan may reserve
a bay and General-skilled mechanic in the same booking
ledger used by repair jobs. Unique owner and resource keys prevent duplicate
bookings; cancellation, revision or verified completion releases its capacity
with booking history in the same transaction.

An assignment stores the task, department and shift as dispatch-time
snapshots; a replacement links to the interrupted assignment it covers.
The current model handles active duty, not scheduled future time intervals.
Workshop completion estimates are independent of one-day bookings and retain
their reason, actor and earlier revisions; an estimate does not authorise a
vehicle's release. Stock corrections append a signed movement with an actor and reason; they
cannot reduce available stock below zero or consume reserved quantities.
Each issue atomically saves a user-entered unit price and extended cost
against its reservation, so later prices cannot rewrite recorded job costs.
This does not value inventory receipts or calculate a stock valuation.
Vehicle recorded spending sums energy, job work and issued parts; job work
orders exclude energy. A missing issue-cost snapshot prevents a total rather
than silently treating the issue as free. Other operating costs are not tracked.
Fuel and charging purchases snapshot the vehicle's latest recorded operating
hours. The energy cost per operating hour uses purchases after the first
snapshot divided by the increase in hours; missing snapshots, non-increasing
hours or a meter correction make the rate unavailable. This is a purchase-based
estimate, not total operating cost, and depends on timely hour-meter updates.

The inspection list presents the latest recorded outcome and independently
registered deadline by vehicle and free-text inspection type. Overdue
deadlines and failed or overdue results block new assignments and release;
a latest failed result creates a safety hold and a job unless the same
inspection failure already has an open defect. A passing result advances a registered deadline only when the
inspection is no older than the deadline's registration. Deadline changes
are append-only, with actor and reason; historical results remain separate.
Unregistered requirements are unknown, and this is not a statutory rules
engine. Overdue deadlines do not interrupt active assignments. Multiple distinct
critical defects can have separate jobs; an individual job can be signed off
without returning the vehicle to service while another job or critical defect
remains open. The downtime report merges overlapping critical-defect periods
per vehicle; date-only timestamps cannot distinguish separate holds on the
same day, and non-defect downtime is not captured. The mandatory
roadworthiness check is currently a job task, not a separately modelled
inspection. Roles are a demonstration OS-user mapping, not a production
identity system or comprehensive authorization. The implementation and validation gaps are listed in
the README; the target model above must not be read as a claim that those
features already exist.
