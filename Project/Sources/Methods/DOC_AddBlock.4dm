#DECLARE($lines : Collection; $block : Collection)
var $remaining; $i : Integer
$remaining:=18-($lines.length%18)
If (($block.length<19) & ($block.length>$remaining))
	For ($i; 1; $remaining)
		$lines.push("")
	End for
End if
For ($i; 0; $block.length-1)
	$lines.push($block[$i])
End for
