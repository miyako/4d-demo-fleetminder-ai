//%attributes = {"invisible":true}
var $picture : Picture
var $file : 4D.File
FORM SCREENSHOT($picture)
If (Form.capturePath=Null)
	$file:=File("/PACKAGE/docs/screenshots/runtime-fleet-board.png")
Else
	$file:=File(Form.capturePath)
End if
$file.parent.create()
WRITE PICTURE FILE($file.platformPath; $picture)
ACCEPT
QUIT 4D
