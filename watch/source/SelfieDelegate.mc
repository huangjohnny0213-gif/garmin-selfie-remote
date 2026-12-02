import Toybox.Application;
import Toybox.Attention;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

class SelfieDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    // START 鍵
    function onSelect() as Boolean {
        var app = Application.getApp() as SelfieApp;
        var id = app.counter.peek();
        if (app.state.onPress(id)) {
            app.counter.next();
            Application.Storage.setValue("nextId", app.counter.peek());
            app.vibrate([new Attention.VibeProfile(30, 100)]);
            Communications.transmit(SelfieProtocol.makeShoot(id), null, new ShootListener(app, id));
            app.restartAckTimer();
        }
        WatchUi.requestUpdate();
        return true;
    }

    // BACK 鍵：交給系統預設行為離開 App
    function onBack() as Boolean {
        return false;
    }
}
