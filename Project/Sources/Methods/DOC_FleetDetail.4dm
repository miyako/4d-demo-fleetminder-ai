#DECLARE -> $lines : Collection
var $rows; $plans; $block : Collection
var $row; $plan : Object
var $search : cs.FleetSearch
var $i : Integer
$lines:=New collection()
DOC_AddLines($lines; "VEHICLE REGISTER / INSPECTION-AWARE STATUS")
DOC_AddLines($lines; "Snapshot at generation; see dossier for history.")
DOC_AddLines($lines; "")
$search:=cs.FleetSearch.new()
$rows:=$search.boardRows("")
$plans:=PLANNER_Rows()
For ($i; 0; $rows.length-1)
	$row:=$rows[$i]
	$plan:=$plans[$i]
	$block:=New collection()
	DOC_AddLines($block; $row.assetCode+" / "+$row.description)
	DOC_AddLines($block; "Department: "+$row.department)
	DOC_AddLines($block; "Status: "+$row.displayStatus+" / Odometer: "+String($row.odometer))
	If (Length($row.inspectionBlock)>0)
		DOC_AddLines($block; "Inspection: "+$row.inspectionBlock)
	End if
	DOC_AddLines($block; "Service: "+$plan.status+" / Plan: "+$plan.planned)
	DOC_AddLines($block; "Next date: "+$plan.nextDate+" / km: "+$plan.nextReading+" / hours: "+$plan.nextHours)
	DOC_AddLines($block; "")
	DOC_AddBlock($lines; $block)
End for
