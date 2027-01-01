#DECLARE($theme : Text; $path : Text) -> $result : Object
var $file : 4D.File
$result:=New object("ok"; False; "message"; "Appearance was not saved.")
If (($theme#"light") & ($theme#"dark") & ($theme#"inherited"))
	$result.message:="Unknown appearance."
	return $result
End if
Try
	$file:=File($path)
	If (Not($file.parent.exists))
		$file.parent.create()
	End if
	$file.setText(JSON Stringify(New object("theme"; $theme)))
	SET APPLICATION COLOR SCHEME($theme)
	$result.ok:=True
	$result.message:="Appearance saved."
Catch
	$result.message:="Could not save appearance: "+String(Last errors[0].message)
End try
