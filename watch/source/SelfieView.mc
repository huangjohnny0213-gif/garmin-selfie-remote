import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class SelfieView extends WatchUi.View {
    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        // AMOLED：黑底省電、防烙印
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(6);
        dc.drawCircle(w / 2, h / 2, w / 4);

        dc.drawText(w / 2, h / 2, Graphics.FONT_MEDIUM, statusText(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function statusText() as String {
        var state = (Application.getApp() as SelfieApp).state;
        var s = state.state();
        if (s == RemoteState.SENDING) {
            return WatchUi.loadResource(Rez.Strings.Sending) as String;
        } else if (s == RemoteState.ACKED) {
            var fmt = WatchUi.loadResource(Rez.Strings.PhoneGot) as String;
            return Lang.format(fmt, [state.currentId()]);
        } else if (s == RemoteState.FAILED) {
            return WatchUi.loadResource(Rez.Strings.NoReply) as String;
        }
        return WatchUi.loadResource(Rez.Strings.StartToShoot) as String;
    }
}
