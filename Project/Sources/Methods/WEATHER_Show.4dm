#DECLARE($result : Object)
If ($result.ok)
	Form.feedback:=$result.source+" · "+String($result.temperature)+" °C · wind "+String($result.wind)+" km/h · observed "+$result.observedAt+" UTC · "+$result.message
Else
	Form.feedback:=$result.message
End if
