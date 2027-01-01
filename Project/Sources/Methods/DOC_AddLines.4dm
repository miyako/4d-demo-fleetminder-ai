#DECLARE($lines : Collection; $text : Text)
var $clean : Text
var $position; $take; $i; $space : Integer
$clean:=Replace string(Replace string($text; Char(13); " "); Char(10); " ")
If (Length($clean)=0)
	$lines.push("")
Else
	$position:=1
	While ($position<=Length($clean))
		$take:=40
		If ((Length($clean)-$position+1)>40)
			$space:=0
			For ($i; 40; 2; -1)
				If (($space=0) & (Substring($clean; $position+$i-1; 1)=" "))
					$space:=$i
				End if
			End for
			If ($space>0)
				$take:=$space-1
			End if
		End if
		$lines.push(Substring($clean; $position; $take))
		$position:=$position+$take
		If (Substring($clean; $position; 1)=" ")
			$position:=$position+1
		End if
	End while
End if
