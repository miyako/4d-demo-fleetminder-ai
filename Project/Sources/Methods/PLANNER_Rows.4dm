#DECLARE -> $rows : Collection
var $vehicles : cs.VehiclesSelection
var $vehicle : cs.VehiclesEntity
var $maintenance : cs.MaintenanceService
var $plans : cs.ServicePlansSelection
var $due : Object
var $state; $nextDate; $nextReading; $nextHours; $planned : Text
var $i : Integer
$rows:=New collection()
$vehicles:=ds.Vehicles.all().orderBy("assetCode")
$maintenance:=cs.MaintenanceService.new()
For ($i; 0; $vehicles.length-1)
	$vehicle:=$vehicles[$i]
	$due:=$maintenance.due($vehicle.ID; Current date)
	If ($due.ok)
		$state:="Not due"
		If ($due.due)
			$state:="Due"
		End if
		$nextDate:=String($due.nextDate; "yyyy-MM-dd")
		$nextReading:=String($due.nextDistance)
		$nextHours:=String($due.nextHours)
	Else
		$state:=$due.message
		$nextDate:="-"
		$nextReading:="-"
		$nextHours:="-"
	End if
	$plans:=ds.ServicePlans.query("vehicleID = :1 and state = :2"; $vehicle.ID; "Planned")
	$planned:="-"
	If ($plans.length=1)
		$planned:=String($plans[0].plannedOn; "yyyy-MM-dd")
	Else
		If ($plans.length>1)
			$planned:="Conflict"
		End if
	End if
	$rows.push(New object("vehicleID"; $vehicle.ID; "asset"; $vehicle.assetCode; "vehicle"; $vehicle.description; "usageClass"; $vehicle.usageClass; "status"; $state; "nextDate"; $nextDate; "nextReading"; $nextReading; "nextHours"; $nextHours; "planned"; $planned))
End for
