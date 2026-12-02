import Toybox.Lang;

// 手錶與 iPhone 之間的訊息格式。
// 手錶 -> 手機：{"cmd"=>"shoot","id"=>N}
// 手機 -> 手錶：{"evt"=>"countdown","id"=>N}
module SelfieProtocol {
    // 規格第 7 節：5 秒內沒收到 countdown 就算失敗
    const ACK_TIMEOUT_MS = 5000;

    function makeShoot(id as Number) as Dictionary {
        return {"cmd" => "shoot", "id" => id};
    }

    // 只有格式完全正確才回傳事件，其餘一律回傳 null
    function parseEvent(msg as Object or Null) as Dictionary or Null {
        if (!(msg instanceof Dictionary)) {
            return null;
        }
        var evt = msg["evt"];
        var id = msg["id"];
        if (!(evt instanceof String) || !(id instanceof Number)) {
            return null;
        }
        return {"evt" => evt, "id" => id};
    }
}
