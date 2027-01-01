MESSAGES OFF
var $checks : Collection
var $report : Object
var $i : Integer
var $allPass : Boolean
$checks:=New collection()
TEST_Check($checks; "closed service booking survives restart"; ds.Bookings.query("state = :1 and servicePlanID > :2"; "Closed"; 0).length=1)
TEST_Check($checks; "cancelled service bookings survive restart"; ds.Bookings.query("state = :1 and servicePlanID > :2"; "Cancelled"; 0).length=2)
TEST_Check($checks; "booking history survives restart"; (ds.BookingEvents.query("kind = :1"; "Closed").length=1) & (ds.BookingEvents.query("kind = :1"; "Cancelled").length=3))
$allPass:=True
For ($i; 0; $checks.length-1)
	If (Not($checks[$i].passed))
		$allPass:=False
	End if
End for
$report:=New object("allPassed"; $allPass; "checks"; $checks; "timestamp"; Timestamp)
File("/PACKAGE/service-capacity-reopen-report.json").setText(JSON Stringify($report; *))
QUIT 4D
