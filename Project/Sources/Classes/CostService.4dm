Function summary($vehicleID : Integer) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $jobs : cs.JobsSelection
var $jobSummary : Object
var $i; $missing : Integer
var $energy; $work; $parts : Real
$result:=New object("ok"; False; "message"; "Recorded cost total is unavailable.")
$vehicle:=ds.Vehicles.get($vehicleID)
If ($vehicle=Null)
	$result.message:="Select a vehicle."
	return $result
End if
$energy:=ds.FuelEvents.query("vehicleID = :1"; $vehicleID).sum("costPence")+ds.EnergyEvents.query("vehicleID = :1"; $vehicleID).sum("costPence")
$jobs:=ds.Jobs.query("vehicleID = :1"; $vehicleID)
For ($i; 0; $jobs.length-1)
	$jobSummary:=This.jobSummary($jobs[$i].ID)
	If (Undefined($jobSummary.missingIssueCosts))
		$result.message:=$jobSummary.message
		return $result
	End if
	$work:=$work+$jobSummary.workPence
	$parts:=$parts+$jobSummary.partsPence
	$missing:=$missing+$jobSummary.missingIssueCosts
End for
$result.energyPence:=$energy
$result.workPence:=$work
$result.partsPence:=$parts
$result.missingIssueCosts:=$missing
If ($missing>0)
	$result.message:="Recorded total unavailable: "+String($missing)+" issued part cost(s) missing."
	return $result
End if
$result.ok:=True
$result.totalPence:=$energy+$work+$parts
$result.message:="Recorded energy, workshop and parts costs totalled."

Function jobSummary($jobID : Integer) -> $result : Object
var $job : cs.JobsEntity
var $reservations : cs.ReservationsSelection
var $costs : cs.PartIssueCostsSelection
var $i; $missing : Integer
var $work; $parts : Real
$result:=New object("ok"; False; "message"; "Job cost total is unavailable.")
$job:=ds.Jobs.get($jobID)
If ($job=Null)
	$result.message:="Select a workshop job."
	return $result
End if
$work:=ds.JobCosts.query("jobID = :1"; $jobID).sum("amountPence")
$reservations:=ds.Reservations.query("jobID = :1 and state = :2"; $jobID; "Consumed")
For ($i; 0; $reservations.length-1)
	$costs:=ds.PartIssueCosts.query("reservationID = :1"; $reservations[$i].ID)
	If ($costs.length=1)
		$parts:=$parts+$costs[0].amountPence
	Else
		$missing:=$missing+1
	End if
End for
$result.workPence:=$work
$result.partsPence:=$parts
$result.missingIssueCosts:=$missing
If ($missing>0)
	$result.message:="Job total unavailable: "+String($missing)+" issued part cost(s) missing."
	return $result
End if
$result.ok:=True
$result.totalPence:=$work+$parts
$result.message:="Recorded job costs totalled."
