Function record($vehicleID : Integer; $kind : Text; $inspectedOn : Date; $nextDue : Date; $outcome : Text; $evidence : Text) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $inspection : cs.InspectionsEntity
var $status : Object
var $user : Text
var $latest : cs.InspectionsSelection
var $defectService : cs.DefectService
var $hold : Object
var $driver : cs.DriversEntity
var $requirements : cs.InspectionRequirementsSelection
var $requirement : cs.InspectionRequirementsEntity
var $inTransaction; $vehicleLocked; $driverLocked : Boolean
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
	$status:=$vehicle.lock()
	If (Not($status.success))
		$result.message:="The vehicle is being changed by another process."
		return $result
	End if
	$vehicleLocked:=True
	$status:=$vehicle.reload()
	If (Not($status.success))
		throw(1003; "Could not reload vehicle: "+String($status.statusText))
	End if
	ds.startTransaction()
	$inTransaction:=True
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
	$latest:=ds.Inspections.query("vehicleID = :1 and kind = :2"; $vehicle.ID; Trim($kind)).orderBy("inspectedOn desc, ID desc")
	$requirements:=ds.InspectionRequirements.query("vehicleID = :1 and kind = :2"; $vehicle.ID; Trim($kind)).orderBy("ID desc")
	If (($outcome="Pass") & ($latest[0].ID=$inspection.ID) & ($requirements.length>0))
		If ($inspectedOn>=$requirements[0].recordedOn)
			$requirement:=ds.InspectionRequirements.new()
			$requirement.vehicleID:=$vehicle.ID
			$requirement.kind:=Trim($kind)
			$requirement.dueOn:=$nextDue
			$requirement.reason:="Passing inspection "+String($inspection.ID)
			$requirement.recordedBy:=$user
			$requirement.recordedOn:=Current date
			$status:=$requirement.save()
			If (Not($status.success))
				throw(1004; "Could not update inspection deadline: "+String($status.statusText))
			End if
		End if
	End if
	If (($outcome="Fail") & ($latest[0].ID=$inspection.ID))
		If (ds.Defects.query("vehicleID = :1 and severity = :2 and state = :3 and description = :4"; $vehicle.ID; "Critical"; "Open"; "Failed inspection: "+Trim($kind)).length=0)
			$defectService:=cs.DefectService.new()
			$hold:=$defectService.reportLocked($vehicle; "Failed inspection: "+Trim($kind); $vehicle.odometer; $vehicle.engineHours; True)
			If (Not($hold.ok))
				throw(1002; "Could not place vehicle on hold: "+$hold.message)
			End if
			If (Not(Undefined($hold.lockedDriver)))
				$driver:=$hold.lockedDriver
				$driverLocked:=True
			End if
		End if
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		If ($driverLocked)
			$driver.unlock()
		End if
		$vehicle.unlock()
		$result.message:="The inspection could not be committed."
		return $result
	End if
	$inTransaction:=False
	If ($driverLocked)
		$driver.unlock()
		$driverLocked:=False
	End if
	$vehicle.unlock()
	$vehicleLocked:=False
	$result.ok:=True
	$result.message:="Inspection recorded."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($driverLocked)
		$driver.unlock()
	End if
	If ($vehicleLocked)
		$vehicle.unlock()
	End if
	$result.message:="Inspection failed: "+String(Last errors[0].message)
End try

Function setRequirement($vehicleID : Integer; $kind : Text; $dueOn : Date; $reason : Text) -> $result : Object
var $vehicle : cs.VehiclesEntity
var $requirement : cs.InspectionRequirementsEntity
var $status : Object
var $user : Text
var $locked : Boolean
$result:=New object("ok"; False; "message"; "Inspection deadline was not recorded.")
$user:=Current system user
$kind:=Trim($kind)
$reason:=Trim($reason)
If ((Length(Trim($user))=0) | (ds.UserRoles.query("systemUser = :1 and role = :2"; $user; "Supervisor").length#1))
	$result.message:="Only a demo supervisor can register an inspection deadline."
	return $result
End if
If ((Length($kind)=0) | (Length($kind)>40) | ($dueOn=!00-00-00!) | (Length($reason)=0) | (Length($reason)>200))
	$result.message:="Enter an inspection type, due date and reason."
	return $result
End if
$vehicle:=ds.Vehicles.get($vehicleID)
If ($vehicle=Null)
	$result.message:="Select a vehicle."
	return $result
End if
Try
	$status:=$vehicle.lock()
	If (Not($status.success))
		$result.message:="The vehicle is being changed by another process."
		return $result
	End if
	$locked:=True
	$requirement:=ds.InspectionRequirements.new()
	$requirement.vehicleID:=$vehicle.ID
	$requirement.kind:=$kind
	$requirement.dueOn:=$dueOn
	$requirement.reason:=$reason
	$requirement.recordedBy:=$user
	$requirement.recordedOn:=Current date
	$status:=$requirement.save()
	If (Not($status.success))
		throw(1005; "Could not save inspection deadline: "+String($status.statusText))
	End if
	$vehicle.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Inspection deadline recorded."
Catch
	If ($locked)
		$vehicle.unlock()
	End if
	$result.message:="Inspection deadline failed: "+String(Last errors[0].message)
End try

Function blockingMessage($vehicleID : Integer) -> $message : Text
var $records : cs.InspectionsSelection
var $record : cs.InspectionsEntity
var $requirements : cs.InspectionRequirementsSelection
var $requirement : cs.InspectionRequirementsEntity
var $i : Integer
var $lastKind : Text
$records:=ds.Inspections.query("vehicleID = :1"; $vehicleID).orderBy("kind, inspectedOn desc, ID desc")
For ($i; 0; $records.length-1)
	$record:=$records[$i]
	If ($record.kind#$lastKind)
		If (($record.outcome="Fail") | ($record.nextDue<Current date))
			$message:="Inspection "+$record.kind+" is failed or overdue."
			return $message
		End if
		$lastKind:=$record.kind
	End if
End for
$lastKind:=""
$requirements:=ds.InspectionRequirements.query("vehicleID = :1"; $vehicleID).orderBy("kind, ID desc")
For ($i; 0; $requirements.length-1)
	$requirement:=$requirements[$i]
	If ($requirement.kind#$lastKind)
		If ($requirement.dueOn<Current date)
			$message:="Inspection "+$requirement.kind+" is overdue."
			return $message
		End if
		$lastKind:=$requirement.kind
	End if
End for

Function calendar() -> $rows : Collection
var $records : cs.InspectionsSelection
var $record : cs.InspectionsEntity
var $requirements : cs.InspectionRequirementsSelection
var $requirement : cs.InspectionRequirementsEntity
var $matching : cs.InspectionsSelection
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
$lastVehicle:=0
$lastKind:=""
$requirements:=ds.InspectionRequirements.all().orderBy("vehicleID, kind, ID desc")
For ($i; 0; $requirements.length-1)
	$requirement:=$requirements[$i]
	If (($requirement.vehicleID#$lastVehicle) | ($requirement.kind#$lastKind))
		$vehicle:=ds.Vehicles.get($requirement.vehicleID)
		If ($vehicle#Null)
			$matching:=ds.Inspections.query("vehicleID = :1 and kind = :2"; $requirement.vehicleID; $requirement.kind)
			$state:="Scheduled"
			If ($requirement.dueOn<Current date)
				$state:="Overdue"
			Else
				If ($requirement.dueOn<=(Current date+30))
					$state:="Due soon"
				End if
			End if
			If ($matching.length>0)
				$state:=$state+" deadline"
			End if
			$rows.push(New object("vehicleID"; $requirement.vehicleID; "asset"; $vehicle.assetCode; "kind"; $requirement.kind; "state"; $state; "due"; $requirement.dueOn; "outcome"; "Required"; "evidence"; $requirement.reason))
		End if
		$lastVehicle:=$requirement.vehicleID
		$lastKind:=$requirement.kind
	End if
End for
