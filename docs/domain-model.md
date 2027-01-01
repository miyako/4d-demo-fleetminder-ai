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
assignments, parts, reservations, stock movements, service records, job
tasks, fuel events, demo user roles, release events, bays, mechanics,
bookings, meter events and inspections. The 4D service classes separate
commands and calculations from form methods. Meter events retain snapshots
of both counters because the source event records the readings observed
together; the vehicle stores current readings for operational checks.

The inspection list presents only the latest recorded outcome by vehicle
and free-text inspection type. It is not a complete statutory compliance
model and does not block dispatch or apply a hold. The mandatory
roadworthiness check is currently a job task, not a separately modelled
inspection. Roles are a demonstration OS-user mapping, not a production
identity system. The implementation and validation gaps are listed in
the README; the target model above must not be read as a claim that those
features already exist.
