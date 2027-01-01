var $folder : Text
var $result : Object
$folder:=Select folder("Choose a folder for the fleet summary")
If (Length($folder)>0)
	$result:=DOC_Report("fleet"; 0; Convert path system to POSIX($folder)+"fleet-status.pdf")
	ALERT($result.message)
End if
