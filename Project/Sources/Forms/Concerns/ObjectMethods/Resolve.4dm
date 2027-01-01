var $service : cs.DefectService
var $result : Object
If (Form.selected=Null)
	Form.feedback:="Select a concern."
	return
End if
$service:=cs.DefectService.new()
$result:=$service.resolveMinor(Form.selected.ID; Form.note)
Form.feedback:=$result.message
If ($result.ok)
	Form.rows:=ds.Defects.query("severity = :1 and state = :2"; "Minor"; "Open").orderBy("reportedOn")
End if
