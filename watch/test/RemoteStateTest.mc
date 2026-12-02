import Toybox.Lang;
import Toybox.Test;

(:test)
function testPressFromIdleSends(logger as Logger) as Boolean {
    var s = new RemoteState();
    Test.assertEqual(s.state(), RemoteState.IDLE);
    Test.assertEqual(s.onPress(1), true);
    Test.assertEqual(s.state(), RemoteState.SENDING);
    return true;
}

(:test)
function testPressWhileSendingIgnored(logger as Logger) as Boolean {
    var s = new RemoteState();
    s.onPress(1);
    Test.assertEqual(s.onPress(2), false);
    Test.assertEqual(s.currentId(), 1);
    return true;
}

(:test)
function testAckMatchesId(logger as Logger) as Boolean {
    var s = new RemoteState();
    s.onPress(5);
    Test.assertEqual(s.onEvent({"evt" => "countdown", "id" => 5}), true);
    Test.assertEqual(s.state(), RemoteState.ACKED);
    return true;
}

(:test)
function testMismatchedIdIgnored(logger as Logger) as Boolean {
    var s = new RemoteState();
    s.onPress(5);
    Test.assertEqual(s.onEvent({"evt" => "countdown", "id" => 4}), false);
    Test.assertEqual(s.state(), RemoteState.SENDING);
    return true;
}

(:test)
function testTimeoutFails(logger as Logger) as Boolean {
    var s = new RemoteState();
    s.onPress(1);
    s.onTimeout();
    Test.assertEqual(s.state(), RemoteState.FAILED);
    Test.assertEqual(s.onPress(2), true);
    return true;
}

(:test)
function testTransmitErrorFails(logger as Logger) as Boolean {
    var s = new RemoteState();
    s.onPress(1);
    s.onTransmitError();
    Test.assertEqual(s.state(), RemoteState.FAILED);
    return true;
}

(:test)
function testTimeoutAfterAckNoop(logger as Logger) as Boolean {
    var s = new RemoteState();
    s.onPress(1);
    s.onEvent({"evt" => "countdown", "id" => 1});
    s.onTimeout();
    Test.assertEqual(s.state(), RemoteState.ACKED);
    return true;
}

(:test)
function testLateCountdownAfterTimeoutIgnored(logger as Logger) as Boolean {
    var s = new RemoteState();
    s.onPress(1);
    s.onTimeout();
    Test.assertEqual(s.onEvent({"evt" => "countdown", "id" => 1}), false);
    Test.assertEqual(s.state(), RemoteState.FAILED);
    return true;
}
