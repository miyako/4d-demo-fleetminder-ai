Function hourSummary($vehicleID : Integer; $events : Collection) -> $result : Object
var $i; $hours; $previous : Integer
var $cost : Real
$result:=New object("ok"; False; "message"; "At least two purchases with increasing recorded operating hours are required.")
If ($events.length<2)
	return $result
End if
If (ds.MeterEvents.query("vehicleID = :1 and source = :2 and recordedOn >= :3 and recordedOn <= :4"; $vehicleID; "Correction"; $events[0].recordedOn; $events[$events.length-1].recordedOn).length>0)
	$result.message:="Cost per operating hour is unavailable across a meter correction."
	return $result
End if
For ($i; 0; $events.length-1)
	If (Not($events[$i].hoursKnown))
		$result.message:="Operating hours are missing for at least one purchase."
		return $result
	End if
	If ($i>0)
		If ($events[$i].engineHours<$previous)
			$result.message:="Recorded operating hours are inconsistent."
			return $result
		End if
		$cost:=$cost+$events[$i].costPence
	End if
	$previous:=$events[$i].engineHours
End for
$hours:=$events[$events.length-1].engineHours-$events[0].engineHours
If ($hours<=0)
	return $result
End if
$result.ok:=True
$result.operatingHours:=$hours
$result.costPence:=$cost
$result.pencePerHour:=Round($cost/$hours; 2)
