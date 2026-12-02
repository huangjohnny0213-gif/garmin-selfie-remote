import Toybox.Application;
import Toybox.Attention;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

class SelfieApp extends Application.AppBase {
    public var state as RemoteState = new RemoteState();
    public var counter as ShotCounter;
    // 全 App 只有一個逾時計時器；每次按下都先停掉舊的再啟動新的，避免舊計時器害到新的一次
    private var _ackTimer as Timer.Timer = new Timer.Timer();

    function initialize() {
        AppBase.initialize();
        counter = new ShotCounter(null);
    }

    function onStart(args as Dictionary or Null) as Void {
        counter = new ShotCounter(Application.Storage.getValue("nextId") as Number or Null);
        Communications.registerForPhoneAppMessages(method(:onPhoneMessage));
    }

    function onStop(args as Dictionary or Null) as Void {
        _ackTimer.stop();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        return [new SelfieView(), new SelfieDelegate()];
    }

    function onPhoneMessage(msg as Communications.PhoneAppMessage) as Void {
        var evt = SelfieProtocol.parseEvent(msg.data);
        if (evt == null) {
            return;
        }
        if (state.onEvent(evt)) {
            _ackTimer.stop();
            vibrate([new Attention.VibeProfile(50, 400)]);
        }
        WatchUi.requestUpdate();
    }

    // 每次接受按下時呼叫：重新計時 ACK_TIMEOUT_MS
    function restartAckTimer() as Void {
        _ackTimer.stop();
        _ackTimer.start(method(:onAckTimeout), SelfieProtocol.ACK_TIMEOUT_MS, false);
    }

    function onAckTimeout() as Void {
        var before = state.state();
        state.onTimeout();
        afterFailureCheck(before);
    }

    // listener 只在它所屬的那一次按下仍在 SENDING 時才會呼叫這裡
    function onTransmitFailed(id as Number) as Void {
        if (state.state() != RemoteState.SENDING || state.currentId() != id) {
            return;
        }
        var before = state.state();
        state.onTransmitError();
        _ackTimer.stop();
        afterFailureCheck(before);
    }

    // 只在「這次才進入 FAILED」時雙震一次
    private function afterFailureCheck(before as Number) as Void {
        if (before != RemoteState.FAILED && state.state() == RemoteState.FAILED) {
            vibrate([new Attention.VibeProfile(50, 150),
                     new Attention.VibeProfile(0, 150),
                     new Attention.VibeProfile(50, 150)]);
        }
        WatchUi.requestUpdate();
    }

    function vibrate(profiles as Array<Attention.VibeProfile>) as Void {
        if (Attention has :vibrate) {
            Attention.vibrate(profiles);
        }
    }
}

// transmit 的結果回呼；記住自己屬於哪一次按下
class ShootListener extends Communications.ConnectionListener {
    private var _app as SelfieApp;
    private var _id as Number;

    function initialize(app as SelfieApp, id as Number) {
        ConnectionListener.initialize();
        _app = app;
        _id = id;
    }

    function onComplete() as Void {
    }

    function onError() as Void {
        _app.onTransmitFailed(_id);
    }
}
