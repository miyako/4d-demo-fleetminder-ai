Function rows($asOf : Date) -> $rows : Collection
var $defects : cs.DefectsSelection
var $jobs : cs.JobsSelection
var $releases : cs.ReleaseEventsSelection
var $defect : cs.DefectsEntity
var $vehicle : cs.VehiclesEntity
var $start; $end : Date
var $i : Integer
var $asset : Text
var $open; $unknown; $newPeriod : Boolean
var $period : Object
$rows:=New collection()
$defects:=ds.Defects.query("severity = :1 and reportedOn <= :2"; "Critical"; $asOf).orderBy("vehicleID, reportedOn, ID")
For ($i; 0; $defects.length-1)
	$defect:=$defects[$i]
	$start:=$defect.reportedOn
	$end:=$asOf
	$open:=True
	$unknown:=False
	If ($defect.state="Resolved")
		$jobs:=ds.Jobs.query("defectID = :1 and state = :2"; $defect.ID; "Closed")
		If ($jobs.length=1)
			$releases:=ds.ReleaseEvents.query("jobID = :1"; $jobs[0].ID)
			If ($releases.length=1)
				If ($releases[0].releasedOn<=$asOf)
					$end:=$releases[0].releasedOn
					$open:=False
				End if
			Else
				$unknown:=True
			End if
		Else
			$unknown:=True
		End if
	End if
	If (($start=!00-00-00!) | ($end<$start))
		$unknown:=True
		$end:=$asOf
	End if
	If ($period=Null)
		$period:=New object()
	End if
	$newPeriod:=True
	If (Not(Undefined($period.vehicleID)))
		$newPeriod:=($period.vehicleID#$defect.vehicleID) | ($start>$period.endDate)
	End if
	If ($newPeriod)
		$vehicle:=ds.Vehicles.get($defect.vehicleID)
		$asset:="Unknown vehicle"
		If ($vehicle#Null)
			$asset:=$vehicle.assetCode
		End if
		$period:=New object("vehicleID"; $defect.vehicleID; "asset"; $asset; "startDate"; $start; "endDate"; $end; "open"; $open; "unknown"; $unknown)
		$rows.push($period)
	Else
		If ($end>$period.endDate)
			$period.endDate:=$end
		End if
		$period.open:=$period.open | $open
		$period.unknown:=$period.unknown | $unknown
	End if
End for
For ($i; 0; $rows.length-1)
	$period:=$rows[$i]
	$period.start:=String($period.startDate; "yyyy-MM-dd")
	$period.end:=String($period.endDate; "yyyy-MM-dd")
	$period.state:="Released"
	If ($period.open)
		$period.state:="Open at report date"
		$period.end:="Still held"
	End if
	$period.days:=$period.endDate-$period.startDate
	$period.daysText:=String($period.days)
	If ($period.unknown)
		$period.state:="Incomplete history"
		$period.end:="Unknown"
		$period.days:=-1
		$period.daysText:="Unknown"
	End if
End for
