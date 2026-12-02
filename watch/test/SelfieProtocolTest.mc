import Toybox.Lang;
import Toybox.Test;

(:test)
function testMakeShoot(logger as Logger) as Boolean {
    var msg = SelfieProtocol.makeShoot(7);
    Test.assertEqual(msg["cmd"], "shoot");
    Test.assertEqual(msg["id"], 7);
    return true;
}

(:test)
function testParseEventOk(logger as Logger) as Boolean {
    var evt = SelfieProtocol.parseEvent({"evt" => "countdown", "id" => 3});
    Test.assert(evt != null);
    Test.assertEqual(evt["evt"], "countdown");
    Test.assertEqual(evt["id"], 3);
    return true;
}

(:test)
function testParseEventRejectsMalformed(logger as Logger) as Boolean {
    Test.assert(SelfieProtocol.parseEvent(null) == null);
    Test.assert(SelfieProtocol.parseEvent("x") == null);
    Test.assert(SelfieProtocol.parseEvent({"evt" => "countdown"}) == null);
    Test.assert(SelfieProtocol.parseEvent({"evt" => "countdown", "id" => "3"}) == null);
    Test.assert(SelfieProtocol.parseEvent({"id" => 3}) == null);
    return true;
}
