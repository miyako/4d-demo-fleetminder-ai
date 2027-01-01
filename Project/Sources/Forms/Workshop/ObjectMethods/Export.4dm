var $folder; $path : Text
var $result : Object
If (Form.selected=Null)
	Form.feedback:="Select a job first."
	return
End if
$folder:=Select folder("Choose a folder for the work order")
If (Length($folder)=0)
	Form.feedback:="Export cancelled."
	return
End if
$path:=Convert path system to POSIX($folder)+"WorkOrder-"+String(Form.selected.ID)+".pdf"
$result:=DOC_WorkOrder(Form.selected.ID; $path)
Form.feedback:=$result.message
