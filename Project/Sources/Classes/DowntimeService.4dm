Function rows($asOf : Date) -> $rows : Collection
var $defects : cs.DefectsSelection
var $jobs : cs.JobsSelection
var $releases : cs.ReleaseEventsSelection
var $defect : cs.DefectsEntity
var $vehicle : cs.VehiclesEntity
var $end : Date
var $days; $i : Integer
var $endText; $daysText; $asset : Text
$rows:=New collection()
$defects:=ds.Defects.query("severity = :1"; "Critical").orderBy("reportedOn desc, ID desc")
For ($i; 0; $defects.length-1)
	$defect:=$defects[$i]
	$vehicle:=ds.Vehicles.get($defect.vehicleID)
	$asset:="Unknown vehicle"
	If ($vehicle#Null)
		$asset:=$vehicle.assetCode
	End if
	$end:=$asOf
	$endText:="Still held"
	$days:=-1
	If ($defect.state="Resolved")
		$jobs:=ds.Jobs.query("defectID = :1 and state = :2"; $defect.ID; "Closed")
		If ($jobs.length=1)
			$releases:=ds.ReleaseEvents.query("jobID = :1"; $jobs[0].ID)
			If ($releases.length=1)
				$end:=$releases[0].releasedOn
				$endText:=String($end; "yyyy-MM-dd")
			Else
				$end:=!00-00-00!
				$endText:="Missing sign-off"
			End if
		Else
			$end:=!00-00-00!
			$endText:="Missing closed job"
		End if
	End if
	If (($end#!00-00-00!) & ($end>=$defect.reportedOn))
		$days:=$end-$defect.reportedOn
	End if
	$daysText:="Unknown"
	If ($days>=0)
		$daysText:=String($days)
	End if
	$rows.push(New object("asset"; $asset; "defect"; $defect.description; "state"; $defect.state; "start"; String($defect.reportedOn; "yyyy-MM-dd"); "end"; $endText; "days"; $days; "daysText"; $daysText))
End for
