#DECLARE -> $rows : Collection
var $assignments : cs.AssignmentsSelection
var $assignment : cs.AssignmentsEntity
var $coverage : Text
var $i : Integer
$rows:=New collection()
$assignments:=ds.Assignments.query("state = :1"; "Interrupted").orderBy("assignedOn desc, ID desc")
For ($i; 0; $assignments.length-1)
	$assignment:=$assignments[$i]
	$coverage:="Needs cover"
	If (ds.Assignments.query("replacesID = :1"; $assignment.ID).length>0)
		$coverage:="Covered"
	End if
	$rows.push(New object("ID"; $assignment.ID; "route"; $assignment.route; "asset"; $assignment.vehicle.assetCode; "driver"; $assignment.driver.fullName; "department"; $assignment.department; "shift"; $assignment.shift; "coverage"; $coverage))
End for
