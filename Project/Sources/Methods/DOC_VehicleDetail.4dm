#DECLARE($vehicle : cs.VehiclesEntity) -> $lines : Collection
var $block; $periods : Collection
var $profiles : cs.VehicleProfilesSelection
var $defects : cs.DefectsSelection
var $services : cs.ServiceRecordsSelection
var $requirements : cs.InspectionRequirementsSelection
var $inspections : cs.InspectionsSelection
var $jobs : cs.JobsSelection
var $assignments : cs.AssignmentsSelection
var $costService : cs.CostService
var $downtime : cs.DowntimeService
var $cost; $period : Object
var $i; $periodCount : Integer
$lines:=New collection()
DOC_AddLines($lines; "VEHICLE PROFILE AND METERS")
DOC_AddLines($lines; "Usage: "+$vehicle.usageClass+" / energy: "+$vehicle.energyType)
DOC_AddLines($lines; "Odometer: "+String($vehicle.odometer)+" / hours: "+String($vehicle.engineHours))
DOC_AddLines($lines; "Service intervals: "+String($vehicle.serviceDays)+" days / "+String($vehicle.serviceDistance)+" km / "+String($vehicle.serviceHours)+" hours")
$profiles:=ds.VehicleProfiles.query("vehicleID = :1"; $vehicle.ID).orderBy("ID desc")
If ($profiles.length>0)
	DOC_AddLines($lines; "Ownership: "+$profiles[0].ownership)
	DOC_AddLines($lines; "Specification: "+$profiles[0].specification)
	If ($profiles[0].warrantyUntil#!00-00-00!)
		DOC_AddLines($lines; "Warranty until: "+String($profiles[0].warrantyUntil; "yyyy-MM-dd"))
		DOC_AddLines($lines; "Warranty reference: "+$profiles[0].warrantyReference)
	End if
Else
	DOC_AddLines($lines; "No ownership/specification profile recorded.")
End if
DOC_AddLines($lines; "")
DOC_AddLines($lines; "RECORDED COSTS")
$costService:=cs.CostService.new()
$cost:=$costService.summary($vehicle.ID)
If ($cost.ok)
	DOC_AddLines($lines; "Energy "+String($cost.energyPence)+"p / work "+String($cost.workPence)+"p / parts "+String($cost.partsPence)+"p")
	DOC_AddLines($lines; "Recorded total: "+String($cost.totalPence)+"p")
Else
	DOC_AddLines($lines; $cost.message)
End if
DOC_AddLines($lines; "")
DOC_AddLines($lines; "ASSIGNMENT HISTORY")
$assignments:=ds.Assignments.query("vehicleID = :1"; $vehicle.ID).orderBy("ID asc")
If ($assignments.length=0)
	DOC_AddLines($lines; "No assignments recorded.")
End if
For ($i; 0; $assignments.length-1)
	$block:=New collection()
	DOC_AddLines($block; "Assignment "+String($assignments[$i].ID)+" / "+$assignments[$i].state)
	DOC_AddLines($block; "Task: "+$assignments[$i].route)
	DOC_AddLines($block; "Driver: "+$assignments[$i].driver.fullName)
	DOC_AddLines($block; "Department: "+$assignments[$i].department+" / shift: "+$assignments[$i].shift)
	DOC_AddLines($block; "Assigned: "+String($assignments[$i].assignedOn; "yyyy-MM-dd"))
	If ($assignments[$i].completedOn#Null)
		DOC_AddLines($block; "Completed: "+String($assignments[$i].completedOn; "yyyy-MM-dd"))
	End if
	If ($assignments[$i].replacesID#Null)
		If ($assignments[$i].replacesID>0)
			DOC_AddLines($block; "Covers interrupted assignment "+String($assignments[$i].replacesID))
		End if
	End if
	DOC_AddLines($block; "")
	DOC_AddBlock($lines; $block)
End for
DOC_AddLines($lines; "CRITICAL DEFECT HOLD PERIODS")
DOC_AddLines($lines; "Days use calendar-date differences only.")
DOC_AddLines($lines; "Other downtime is not included.")
$downtime:=cs.DowntimeService.new()
$periods:=$downtime.rows(Current date)
For ($i; 0; $periods.length-1)
	$period:=$periods[$i]
	If ($period.vehicleID=$vehicle.ID)
		$periodCount:=$periodCount+1
		$block:=New collection()
		DOC_AddLines($block; $period.start+" / "+$period.end)
		DOC_AddLines($block; $period.state+" / days: "+$period.daysText)
		DOC_AddLines($block; "")
		DOC_AddBlock($lines; $block)
	End if
End for
If ($periodCount=0)
	DOC_AddLines($lines; "No critical defect holds recorded.")
End if
DOC_AddLines($lines; "")
DOC_AddLines($lines; "DEFECT HISTORY")
$defects:=ds.Defects.query("vehicleID = :1"; $vehicle.ID).orderBy("ID asc")
If ($defects.length=0)
	DOC_AddLines($lines; "No defects recorded.")
End if
For ($i; 0; $defects.length-1)
	$block:=New collection()
	DOC_AddLines($block; "Defect "+String($defects[$i].ID)+" / "+$defects[$i].severity+" / "+$defects[$i].state)
	DOC_AddLines($block; $defects[$i].description)
	DOC_AddLines($block; "Reported "+String($defects[$i].reportedOn; "yyyy-MM-dd")+" / odometer "+String($defects[$i].reading))
	If (Length($defects[$i].resolution)>0)
		DOC_AddLines($block; "Resolution: "+$defects[$i].resolution)
	End if
	DOC_AddLines($block; "")
	DOC_AddBlock($lines; $block)
End for
DOC_AddLines($lines; "WORKSHOP JOBS")
$jobs:=ds.Jobs.query("vehicleID = :1"; $vehicle.ID).orderBy("ID asc")
If ($jobs.length=0)
	DOC_AddLines($lines; "No jobs recorded.")
End if
For ($i; 0; $jobs.length-1)
	DOC_AddLines($lines; "WO-"+String($jobs[$i].ID)+" / "+$jobs[$i].state+" / opened "+String($jobs[$i].openedOn; "yyyy-MM-dd"))
End for
DOC_AddLines($lines; "")
DOC_AddLines($lines; "VERIFIED SERVICE HISTORY")
$services:=ds.ServiceRecords.query("vehicleID = :1 and verified = :2"; $vehicle.ID; True).orderBy("serviceDate asc, ID asc")
If ($services.length=0)
	DOC_AddLines($lines; "No verified services recorded.")
End if
For ($i; 0; $services.length-1)
	$block:=New collection()
	DOC_AddLines($block; String($services[$i].serviceDate; "yyyy-MM-dd")+" / km "+String($services[$i].reading)+" / hours "+String($services[$i].engineHours))
	DOC_AddLines($block; "Reference: "+$services[$i].reference+" / verified by "+$services[$i].verifiedBy)
	DOC_AddBlock($lines; $block)
End for
DOC_AddLines($lines; "")
DOC_AddLines($lines; "INSPECTION DEADLINE REGISTRATION HISTORY")
$requirements:=ds.InspectionRequirements.query("vehicleID = :1"; $vehicle.ID).orderBy("ID asc")
If ($requirements.length=0)
	DOC_AddLines($lines; "No deadlines registered; requirements unknown.")
End if
For ($i; 0; $requirements.length-1)
	$block:=New collection()
	DOC_AddLines($block; $requirements[$i].kind+" / due "+String($requirements[$i].dueOn; "yyyy-MM-dd"))
	DOC_AddLines($block; "Registered "+String($requirements[$i].recordedOn; "yyyy-MM-dd")+" by "+$requirements[$i].recordedBy)
	DOC_AddLines($block; "Reason: "+$requirements[$i].reason)
	DOC_AddBlock($lines; $block)
End for
DOC_AddLines($lines; "")
DOC_AddLines($lines; "INSPECTION RESULTS")
$inspections:=ds.Inspections.query("vehicleID = :1"; $vehicle.ID).orderBy("inspectedOn asc, ID asc")
If ($inspections.length=0)
	DOC_AddLines($lines; "No inspection results recorded.")
End if
For ($i; 0; $inspections.length-1)
	$block:=New collection()
	DOC_AddLines($block; $inspections[$i].kind+" / "+$inspections[$i].outcome+" / "+String($inspections[$i].inspectedOn; "yyyy-MM-dd"))
	DOC_AddLines($block; "Next due "+String($inspections[$i].nextDue; "yyyy-MM-dd"))
	DOC_AddLines($block; "Evidence: "+$inspections[$i].evidence)
	DOC_AddBlock($lines; $block)
End for
