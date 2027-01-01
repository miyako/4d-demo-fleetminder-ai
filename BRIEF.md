## 8. FleetMinder --- municipal vehicle fleet and workshop

**Business:** Westborough Services maintains a mixed fleet of vans,
refuse vehicles, sweepers, pool cars, and specialist equipment for
municipal departments. Vehicle availability affects public services, and
maintenance records must support safety and cost control.

**Product objective:** Build a fleet management application connecting
vehicle assignment, defects, planned maintenance, workshop jobs,
inspections, parts, fuel, and operating cost.

**Core users:** Fleet manager, duty dispatcher, workshop supervisor,
mechanic, department administrator.

**Principal workflows:** 1. Register vehicles, equipment, ownership,
department, specification, service intervals, warranties, and statutory
inspection dates. 2. Assign vehicles to departments, drivers, shifts,
and operational tasks. 3. Record daily checks and driver-reported
defects, including severity, photographs or attachment references, and
odometer/hour-meter reading. 4. Automatically place unsafe vehicles out
of service and create workshop jobs. 5. Schedule preventive maintenance
based on time, distance, engine hours, and usage class. 6. Plan workshop
bays, mechanics, skills, parts, and estimated completion dates. 7.
Record labour, parts issued, subcontract work, and repair outcomes. 8.
Track fuel/energy transactions and calculate cost per distance or
operating hour. 9. Release vehicles back to service only after required
checks and authorised sign-off.

**Rules the application must enforce:** - A vehicle with a
safety-critical open defect cannot be assigned to operational duty. -
Odometer/hour-meter readings cannot move backwards without an authorised
correction record. - A maintenance job cannot close while mandatory
tasks or inspections remain incomplete. - Parts availability is
ledger-based; issuing parts reserves and consumes stock
transactionally. - Preventive maintenance due status is calculated from
the latest verified service and usage. - Vehicle assignment must respect
licence/qualification requirements and vehicle availability.

**Key screens and outputs:** Fleet status board; vehicle dossier; defect
intake; service planner; workshop board; parts inventory; driver/vehicle
assignment; compliance calendar; fuel and cost analysis; vehicle
downtime report.

**Demonstration scenario:** A driver reports a brake defect during a
morning check. The vehicle is immediately removed from the available
pool, a workshop job is created, the dispatcher sees the affected route,
and a qualified replacement vehicle is assigned. The original vehicle
returns to service only after sign-off.

**Acceptance evidence:** Safety hold enforcement; assignment
eligibility; odometer monotonicity; maintenance due calculations; parts
ledger; workshop capacity; release gates; downtime and cost
calculations; restart persistence.
