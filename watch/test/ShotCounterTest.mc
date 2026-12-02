import Toybox.Lang;
import Toybox.Test;

(:test)
function testCounterStartsAtOne(logger as Logger) as Boolean {
    var c = new ShotCounter(null);
    Test.assertEqual(c.next(), 1);
    Test.assertEqual(c.next(), 2);
    return true;
}

(:test)
function testCounterResumesFromStored(logger as Logger) as Boolean {
    var c = new ShotCounter(42);
    Test.assertEqual(c.next(), 42);
    Test.assertEqual(c.peek(), 43);
    return true;
}
