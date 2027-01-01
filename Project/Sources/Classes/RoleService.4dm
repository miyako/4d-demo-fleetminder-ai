Function setRole($subject : Text; $newRole : Text; $reason : Text) -> $result : Object
var $control : cs.RoleControlEntity
var $roles : cs.UserRolesSelection
var $role : cs.UserRolesEntity
var $event : cs.RoleEventsEntity
var $status : Object
var $actor; $previous : Text
var $locked; $inTransaction : Boolean
$result:=New object("ok"; False; "message"; "Role was not changed.")
$actor:=Current system user
$subject:=Trim($subject)
$reason:=Trim($reason)
If ((Length($subject)=0) | (Length($subject)>120) | (Length($reason)=0) | (Length($reason)>200))
	$result.message:="Enter an operating system user and a reason."
	return $result
End if
If (($newRole#"Supervisor") & ($newRole#"Mechanic") & ($newRole#"Dispatcher") & ($newRole#"Manager") & ($newRole#"Disabled"))
	$result.message:="Role must be Supervisor, Mechanic, Dispatcher, Manager or Disabled."
	return $result
End if
If (ds.RoleControl.all().length#1)
	$result.message:="The demo role-control record is missing."
	return $result
End if
$control:=ds.RoleControl.all()[0]
Try
	$status:=$control.lock()
	If (Not($status.success))
		$result.message:="Role administration is busy."
		return $result
	End if
	$locked:=True
	If ((Length(Trim($actor))=0) | (ds.UserRoles.query("systemUser = :1 and role = :2"; $actor; "Supervisor").length#1))
		$control.unlock()
		$result.message:="The current operating system user is not a demo supervisor."
		return $result
	End if
	$roles:=ds.UserRoles.query("systemUser = :1"; $subject)
	$previous:="Unassigned"
	If ($roles.length>0)
		$role:=$roles[0]
		$previous:=$role.role
		If ($previous=$newRole)
			$control.unlock()
			$result.ok:=True
			$result.message:="That user already has this role."
			return $result
		End if
		If (($previous="Supervisor") & ($newRole#"Supervisor") & (ds.UserRoles.query("role = :1"; "Supervisor").length<=1))
			$control.unlock()
			$result.message:="The last demo supervisor cannot be removed."
			return $result
		End if
	Else
		If ($newRole="Disabled")
			$control.unlock()
			$result.message:="That user has no role to disable."
			return $result
		End if
		$role:=ds.UserRoles.new()
		$role.systemUser:=$subject
	End if
	ds.startTransaction()
	$inTransaction:=True
	$role.role:=$newRole
	$status:=$role.save()
	If (Not($status.success))
		throw(1001; "Could not save role: "+String($status.statusText))
	End if
	$event:=ds.RoleEvents.new()
	$event.subject:=$subject
	$event.previousRole:=$previous
	$event.newRole:=$newRole
	$event.reason:=$reason
	$event.actor:=$actor
	$event.recordedOn:=Current date
	$status:=$event.save()
	If (Not($status.success))
		throw(1002; "Could not save role history: "+String($status.statusText))
	End if
	If (Not(ds.validateTransaction()))
		ds.cancelTransaction()
		$inTransaction:=False
		$control.unlock()
		$result.message:="The role change could not be committed."
		return $result
	End if
	$inTransaction:=False
	$control.unlock()
	$locked:=False
	$result.ok:=True
	$result.message:="Role change recorded."
Catch
	If ($inTransaction)
		ds.cancelTransaction()
	End if
	If ($locked)
		$control.unlock()
	End if
	$result.message:="Role change failed: "+String(Last errors[0].message)
End try
