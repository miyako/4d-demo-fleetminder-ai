#DECLARE($path : Text) -> $result : Object
var $file : 4D.File
var $data : Object
$result:=New object("ok"; True; "theme"; "light"; "message"; "")
$file:=File($path)
If (Not($file.exists))
	return $result
End if
Try
	$data:=JSON Parse($file.getText())
	If (Value type($data.theme)#Is text)
		$result.ok:=False
		$result.message:="Appearance preference is invalid; light mode is being used."
		return $result
	End if
	If (($data.theme#"light") & ($data.theme#"dark") & ($data.theme#"inherited"))
		$result.ok:=False
		$result.message:="Appearance preference is invalid; light mode is being used."
		return $result
	End if
	$result.theme:=$data.theme
Catch
	$result.ok:=False
	$result.message:="Could not read appearance preference: "+String(Last errors[0].message)
End try
