import Toybox.Lang;

// 拍攝編號計數器。只管數字；存檔（Application.Storage）由呼叫端負責。
class ShotCounter {
    private var _next as Number;

    // stored 是上次存下來的「下一個編號」，null 代表第一次使用
    function initialize(stored as Number or Null) {
        _next = (stored == null) ? 1 : stored;
    }

    // 回傳目前的編號，並把內部值加 1
    function next() as Number {
        var current = _next;
        _next = current + 1;
        return current;
    }

    // 下一次 next() 會給的值，給存檔用
    function peek() as Number {
        return _next;
    }
}
