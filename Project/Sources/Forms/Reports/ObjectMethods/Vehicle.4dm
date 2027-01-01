var $folder : Text
var $result : Object
If (Form.vehicleID=0)
	ALERT("Select a vehicle on the fleet board first.")
Else
	$folder:=Select folder("Choose a folder for the vehicle dossier")
	If (Length($folder)>0)
		$result:=DOC_Report("vehicle"; Form.vehicleID; Convert path system to POSIX($folder)+"vehicle-dossier-"+String(Form.vehicleID)+".pdf")
		ALERT($result.message)
	End if
End if
