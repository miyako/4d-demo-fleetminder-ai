Function parse($body : Object) -> $result : Object
$result:=New object("ok"; False; "message"; "Weather response did not contain valid current conditions.")
If (Value type($body.current)#Is object) | (Value type($body.current_units)#Is object)
	return $result
End if
If (Value type($body.current.temperature_2m)#Is real) | (Value type($body.current.wind_speed_10m)#Is real) | (Value type($body.current.time)#Is text)
	return $result
End if
If (($body.current_units.temperature_2m#"°C") | ($body.current_units.wind_speed_10m#"km/h"))
	return $result
End if
If (($body.current.temperature_2m< -90) | ($body.current.temperature_2m>65) | ($body.current.wind_speed_10m<0) | ($body.current.wind_speed_10m>400) | (Length($body.current.time)=0))
	return $result
End if
$result.ok:=True
$result.temperature:=$body.current.temperature_2m
$result.wind:=$body.current.wind_speed_10m
$result.observedAt:=$body.current.time
$result.source:="Open-Meteo / London demonstration coordinates"

Function validCache($cached : Object) -> $valid : Boolean
If ($cached=Null)
	return False
End if
If (Value type($cached.temperature)#Is real) | (Value type($cached.wind)#Is real) | (Value type($cached.observedAt)#Is text) | (Value type($cached.retrievedAt)#Is text) | (Value type($cached.bucket)#Is text)
	return False
End if
$valid:=($cached.ok=True) & ($cached.source="Open-Meteo / London demonstration coordinates") & ($cached.temperature>= -90) & ($cached.temperature<=65) & ($cached.wind>=0) & ($cached.wind<=400) & (Length($cached.observedAt)>0) & (Length($cached.retrievedAt)>0)

Function current() -> $result : Object
var $cache : 4D.File
var $cached; $response; $parsed; $options : Object
var $request : 4D.HTTPRequest
var $bucket : Text
var $cacheProblem : Boolean
$result:=New object("ok"; False; "message"; "Weather is unavailable; fleet operations remain available.")
$bucket:=String(Current date; "yyyy-MM-dd")+"-"+String(Int(Current time/900))
$cache:=File("/PACKAGE/Settings/weather-cache.json")
If ($cache.exists)
	Try
		$cached:=JSON Parse($cache.getText())
		If (This.validCache($cached))
			If ($cached.bucket=$bucket)
				$cached.message:="Cached Open-Meteo conditions."
				return $cached
			End if
		Else
			$cacheProblem:=True
			$cached:=Null
		End if
	Catch
		$cacheProblem:=True
		$cached:=Null
	End try
End if
Try
	$options:=New object("method"; "GET"; "dataType"; "object"; "timeout"; 8)
	$request:=4D.HTTPRequest.new("https://api.open-meteo.com/v1/forecast?latitude=51.5072&longitude=-0.1276&current=temperature_2m,wind_speed_10m&timezone=UTC"; $options)
	$request.wait()
	If (Undefined($request.response))
		throw(1001; "No HTTP response.")
	End if
	$response:=$request.response
	If ($response.status#200)
		throw(1002; "Weather service returned HTTP "+String($response.status))
	End if
	If (Value type($response.body)#Is object)
		throw(1003; "Weather service returned a non-object response.")
	End if
	$parsed:=This.parse($response.body)
	If (Not($parsed.ok))
		throw(1004; $parsed.message)
	End if
	$parsed.bucket:=$bucket
	$parsed.retrievedAt:=Timestamp
	$parsed.message:="Current Open-Meteo conditions."
	$cache.parent.create()
	$cache.setText(JSON Stringify($parsed; *))
	$result:=$parsed
Catch
	$result.message:="Weather request failed: "+String(Last errors[0].message)
	If (This.validCache($cached))
		$cached.message:="Cached conditions; refresh failed: "+String(Last errors[0].message)
		$result:=$cached
	Else
		If ($cacheProblem)
			$result.message:=$result.message+" The local cache was unreadable."
		End if
	End if
End try
