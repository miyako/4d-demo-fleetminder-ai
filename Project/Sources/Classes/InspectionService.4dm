Function record($vehicleID : Integer; $kind : Text; $inspectedOn : Date; $nextDue : Date; $outcome : Text; $evidence : Text) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $inspection : cs.InspectionsEntity
var $status : Object
var $user : Text
$result:=New object("ok"; False; "message"; "Inspection was not recorded.")
$user:=Current system user
If ((Length(Trim($user))=0) | (ds.UserRoles.query("systemUser = :1 and role = :2"; $user; "Supervisor").length#1))
	$result.message:="The current operating system user is not a demo supervisor."
	return $result
End if
If ((Length(Trim($kind))=0) | (Length($kind)>40) | (Length(Trim($evidence))=0) | (Length($evidence)>120))
	$result.message:="Enter an inspection type and evidence reference."
	return $result
End if
If (($outcome#"Pass") & ($outcome#"Fail"))
	$result.message:="Outcome must be Pass or Fail."
	return $result
End if
If (($inspectedOn=!00-00-00!) | ($inspectedOn>Current date) | ($nextDue=!00-00-00!) | ($nextDue<$inspectedOn))
	$result.message:="Enter a valid inspection date and next due date."
	return $result
End if
$vehicle:=ds.Vehicles.get($vehicleID)
If ($vehicle=Null)
	$result.message:="Select a vehicle."
	return $result
End if
Try
	$inspection:=ds.Inspections.new()
	$inspection.vehicleID:=$vehicle.ID
	$inspection.kind:=Trim($kind)
	$inspection.inspectedOn:=$inspectedOn
	$inspection.nextDue:=$nextDue
	$inspection.outcome:=$outcome
	$inspection.evidence:=Trim($evidence)
	$inspection.recordedBy:=$user
	$status:=$inspection.save()
	If (Not($status.success))
		throw(1001; "Could not save inspection: "+String($status.statusText))
	End if
	$result.ok:=True
	$result.message:="Inspection recorded. A failed inspection does not automatically apply a safety hold."
Catch
	$result.message:="Inspection failed: "+String(Last errors[0].message)
End try

Function calendar() -> $rows : Collection
var $records : cs.InspectionsSelection
var $record : cs.InspectionsEntity
var $vehicle : cs.VehiclesEntity
var $i; $lastVehicle : Integer
var $lastKind; $state : Text
$rows:=New collection()
$records:=ds.Inspections.all().orderBy("vehicleID, kind, inspectedOn desc, ID desc")
For ($i; 0; $records.length-1)
	$record:=$records[$i]
	If (($record.vehicleID#$lastVehicle) | ($record.kind#$lastKind))
		$vehicle:=ds.Vehicles.get($record.vehicleID)
		If ($vehicle#Null)
			$state:="Current"
			If ($record.outcome="Fail")
				$state:="Failed"
			Else
				If ($record.nextDue<Current date)
					$state:="Overdue"
				Else
					If ($record.nextDue<=(Current date+30))
						$state:="Due soon"
					End if
				End if
			End if
			$rows.push(New object("vehicleID"; $record.vehicleID; "asset"; $vehicle.assetCode; "kind"; $record.kind; "state"; $state; "due"; $record.nextDue; "outcome"; $record.outcome; "evidence"; $record.evidence))
		End if
		$lastVehicle:=$record.vehicleID
		$lastKind:=$record.kind
	End if
End for
