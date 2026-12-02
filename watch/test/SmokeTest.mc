import Toybox.Lang;
import Toybox.Test;

(:test)
function smokeTestRuns(logger as Logger) as Boolean {
    Test.assertEqual(1 + 1, 2);
    return true;
}
