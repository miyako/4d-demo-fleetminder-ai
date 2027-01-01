#DECLARE($formName : Text; $data : Object; $path : Text) -> $result : Object
var $file : 4D.File
var $height; $attempt : Integer
var $printing : Boolean
$result:=New object("ok"; False; "message"; "PDF was not exported.")
If (Length(Trim($path))=0)
	$result.message:="Choose a destination."
	return $result
End if
$file:=File($path)
If ($file.exists)
	$result.message:="The destination already exists. Choose a new file."
	return $result
End if
Try
	SET PRINT OPTION(Destination option; 3; $file.platformPath)
	OPEN PRINTING JOB
	$printing:=True
	$height:=Print form($formName; $data; Form detail)
	CLOSE PRINTING JOB
	$printing:=False
	For ($attempt; 1; 30)
		If ($file.exists)
			If ($file.size>0)
				$result.ok:=True
				$result.message:="PDF exported."
				return $result
			End if
		End if
		DELAY PROCESS(Current process; 6)
	End for
	$result.message:="The print job did not produce the requested PDF."
Catch
	If ($printing)
		CLOSE PRINTING JOB
	End if
	$result.message:="PDF export failed: "+String(Last errors[0].message)
End try
