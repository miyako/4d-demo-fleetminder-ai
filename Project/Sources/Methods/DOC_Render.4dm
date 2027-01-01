#DECLARE($formName : Text; $data : Object; $path : Text) -> $result : Object
var $file : 4D.File
var $height; $attempt; $offset; $i; $page : Integer
var $printing : Boolean
var $detail : Object
var $pageLines : Collection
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
	If (Not(Undefined($data.lines)))
		$page:=1
		For ($offset; 0; $data.lines.length-1; 18)
			PAGE BREAK
			$page:=$page+1
			$pageLines:=New collection()
			For ($i; 0; 17)
				If (($offset+$i)<$data.lines.length)
					$pageLines.push($data.lines[$offset+$i])
				Else
					$pageLines.push("")
				End if
			End for
			$detail:=New object("title"; $data.detailTitle; "number"; $data.number; "asset"; $data.asset; "page"; "PAGE "+String($page); "lines"; $pageLines)
			$height:=Print form("WorkOrderDetail"; $detail; Form detail)
		End for
	End if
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
