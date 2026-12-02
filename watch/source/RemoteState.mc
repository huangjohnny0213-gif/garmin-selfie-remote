import Toybox.Lang;

// 遙控器狀態機：IDLE -> SENDING -> ACKED / FAILED
class RemoteState {
    public static const IDLE = 0;
    public static const SENDING = 1;
    public static const ACKED = 2;
    public static const FAILED = 3;

    private var _state as Number = IDLE;
    private var _id as Number or Null = null;

    function initialize() {
    }

    // 回傳 true 表示呼叫端要送出訊息
    function onPress(id as Number) as Boolean {
        if (_state == SENDING) {
            return false;
        }
        _state = SENDING;
        _id = id;
        return true;
    }

    function onTransmitError() as Void {
        if (_state == SENDING) {
            _state = FAILED;
        }
    }

    // 回傳 true 表示手機已確認倒數，呼叫端要震動
    function onEvent(evt as Dictionary) as Boolean {
        if (_state != SENDING) {
            return false;
        }
        if (!"countdown".equals(evt["evt"]) || evt["id"] != _id) {
            return false;
        }
        _state = ACKED;
        return true;
    }

    function onTimeout() as Void {
        if (_state == SENDING) {
            _state = FAILED;
        }
    }

    function state() as Number {
        return _state;
    }

    function currentId() as Number or Null {
        return _id;
    }
}
