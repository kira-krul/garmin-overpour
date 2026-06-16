using Toybox.Application;
using Toybox.WatchUi;
using Toybox.Timer;
using Toybox.BluetoothLowEnergy as Ble;
using Toybox.Attention;

const STATE_IDLE = 0;
const STATE_COUNTDOWN = 1;
const STATE_BREW = 2;
const STATE_PAUSED = 4;
const STATE_DRAWDOWN = 5;
const STATE_DONE = 3;

const SCALE_DISCONNECTED = 0;
const SCALE_CONNECTED = 1;

const RECONNECT_INTERVAL = 5000;

// Acaia old-style (HIDS) — single characteristic for both commands and weight notifications.
// Pyxis-style 49535343-… proprietary service was tried but device did not expose it (A23: getService returned null).
const SERVICE_UUID     = Ble.longToUuid(0x0000182000001000L, 0x800000805F9B34FBL);
const CMD_CHAR_UUID    = Ble.longToUuid(0x00002A8000001000L, 0x800000805F9B34FBL);
const NOTIFY_CHAR_UUID = CMD_CHAR_UUID;

const HEADER1 = 0xEF;
const HEADER2 = 0xDD;

const MSG_HEARTBEAT = 0x00;
const MSG_TARE = 0x04;
const MSG_IDENTIFY = 0x0B;
const MSG_NOTIFY_REQUEST = 0x0C;

const HEARTBEAT_INTERVAL = 5000;
const SCALE_NAME_PREFIX = "ACAIA";

const ABLE_IDLE = 0;
const ABLE_SCANNING = 1;
const ABLE_PAIRING = 2;
const ABLE_SETTING_UP = 3;
const ABLE_READY = 4;

class AcaiaBleHandler extends Ble.BleDelegate {
    var app;
    var device;
    var cmdChar;
    var notifyChar;
    var heartbeatTimer;
    var state;

    function initialize(appRef) {
        BleDelegate.initialize();
        self.app = appRef;
        device = null;
        cmdChar = null;
        notifyChar = null;
        heartbeatTimer = null;
        state = ABLE_IDLE;
    }

    // ---- Debug surface — write directly to app + requestUpdate ----

    function _dbg(step, msg) {
        if (app != null) {
            app.bleStep = step;
            app.bleDebug = msg;
            WatchUi.requestUpdate();
        }
    }

    // ---- Public API ----

    function start() {
        if (state != ABLE_IDLE) {
            _dbg(99, "not idle");
            return;
        }
        try {
            state = ABLE_SCANNING;
            _dbg(2, "setDelegate");
            Ble.setDelegate(self);
            _dbg(3, "regProfile");
            Ble.registerProfile(_buildProfile());
            _dbg(4, "profile reg");
        } catch (ex) {
            _dbg(98, "err start");
            _reset();
        }
    }

    function stop() {
        _stopHeartbeat();
        try {
            if (device != null) { Ble.unpairDevice(device); }
        } catch (ex) {}
        try { Ble.setScanState(Ble.SCAN_STATE_OFF); } catch (ex) {}
        _reset();
    }

    function tare() {
        _writeCmd(_encode(MSG_TARE, [0]));
    }

    function isReady() { return state == ABLE_READY; }

    // ---- Profile ----

    function _buildProfile() {
        // Old-style: one characteristic carries both commands and notifications.
        // CCCD descriptor is on that single characteristic.
        return {
            :uuid => SERVICE_UUID,
            :characteristics => [
                { :uuid => CMD_CHAR_UUID,
                  :descriptors => [ Ble.cccdUuid() ] }
            ]
        };
    }

    function _reset() {
        device = null;
        cmdChar = null;
        notifyChar = null;
        state = ABLE_IDLE;
        setupPhase = 0;
    }

    // ---- BleDelegate callbacks ----

    function onProfileRegister(uuid, status) {
        if (status != Ble.STATUS_SUCCESS) {
            _dbg(91, "profile err " + status);
            _reset();
            return;
        }
        _dbg(5, "profile ok");
        try {
            Ble.setScanState(Ble.SCAN_STATE_SCANNING);
            _dbg(6, "scan on");
        } catch (ex) {
            _dbg(92, "err setScan");
            _reset();
        }
    }

    function onScanStateChange(scanState, status) {
        if (status != Ble.STATUS_SUCCESS) {
            _dbg(93, "scanState err " + status);
        }
    }

    function onScanResults(scanResults) {
        if (state != ABLE_SCANNING) { return; }
        var found = null;
        for (var r = scanResults.next(); r != null; r = scanResults.next()) {
            var sr = r as Ble.ScanResult;
            var name = sr.getDeviceName();
            if (name != null && _startsWith(name, SCALE_NAME_PREFIX)) {
                found = sr;
                break;
            }
        }
        if (found == null) {
            _dbg(60, "scan...");
            return;
        }
        _dbg(7, "found");
        try { Ble.setScanState(Ble.SCAN_STATE_OFF); } catch (ex) {}
        state = ABLE_PAIRING;
        try {
            device = Ble.pairDevice(found);
        } catch (ex) {
            _dbg(94, "pair ex");
            _reset();
            return;
        }
        if (device == null) {
            _dbg(95, "pair null");
            _reset();
            return;
        }
        _dbg(8, "pairing");
    }

    function onConnectedStateChanged(dev, newState) {
        if (newState == Ble.CONNECTION_STATE_CONNECTED) {
            _dbg(9, "connected");
            self.device = dev;
            _setupDevice();
        } else if (newState == Ble.CONNECTION_STATE_DISCONNECTED) {
            _dbg(97, "disconn");
            _stopHeartbeat();
            _reset();
            if (app != null) { app.onScaleDisconnected(); }
        }
    }

    function _setupDevice() {
        state = ABLE_SETTING_UP;
        var svc = device.getService(SERVICE_UUID);
        if (svc == null) { _dbg(81, "no svc"); _failSetup(); return; }
        cmdChar = svc.getCharacteristic(CMD_CHAR_UUID);
        if (cmdChar == null) { _dbg(82, "no cmd ch"); _failSetup(); return; }
        notifyChar = cmdChar;
        var cccd = notifyChar.getDescriptor(Ble.cccdUuid());
        if (cccd == null) { _dbg(84, "no cccd"); _failSetup(); return; }
        _dbg(10, "cccd write");
        var data = new [2]b;
        data[0] = 0x01;
        data[1] = 0x00;
        try {
            cccd.requestWrite(data);
        } catch (ex) {
            _dbg(85, "cccd ex");
            _failSetup();
        }
    }

    function _failSetup() {
        _stopHeartbeat();
        _reset();
        if (app != null) { app.onScaleDisconnected(); }
    }

    var setupPhase;

    function onDescriptorWrite(descriptor, status) {
        if (status != Ble.STATUS_SUCCESS) {
            _dbg(86, "cccd err " + status);
            _failSetup();
            return;
        }
        _dbg(11, "cccd ok");
        // Chain: id -> (write done) -> notify request -> ready
        setupPhase = 1;
        _writeCmd(_encodeId());
    }

    function onCharacteristicWrite(ch, status) {
        if (status != Ble.STATUS_SUCCESS) {
            _dbg(96, "wr err " + status);
        }
        if (setupPhase == 1) {
            setupPhase = 2;
            _writeCmd(_encodeNotifyRequest());
            return;
        }
        if (setupPhase == 2) {
            setupPhase = 3;
            state = ABLE_READY;
            _dbg(12, "ready");
            if (app != null) { app.onScaleConnected(); }
            _startHeartbeat();
        }
    }

    function onCharacteristicChanged(characteristic, value) {
        try {
            _processNotification(value);
            WatchUi.requestUpdate();
        } catch (ex) {
            _dbg(89, "ntf err");
        }
    }

    // ---- Notification parsing ----

    function _processNotification(data) {
        if (data.size() == 10) {
            var unit = data[6] & 0xFF;
            if (unit == 2) {
                var lo = data[2] & 0xFF;
                var hi = data[3] & 0xFF;
                var sign = data[7] & 0xFF;
                var w = (hi << 8) | lo;
                var f = w * 1.0 / 100.0;
                if ((sign & 0x02) == 0x02) { f *= -1; }
                f = Math.round(f * 10) / 10;
                if (app != null) { app.onScaleWeight(f); }
            }
        }
    }

    // ---- Encoding (matches pyacaia) ----

    function _encode(msgType, payload) {
        var msg = new [payload.size() + 5]b;
        msg[0] = HEADER1;
        msg[1] = HEADER2;
        msg[2] = msgType;
        var c1 = 0;
        var c2 = 0;
        for (var i = 0; i < payload.size(); i++) {
            var v = payload[i] & 0xFF;
            msg[3 + i] = v;
            if (i % 2 == 0) { c1 += v; } else { c2 += v; }
        }
        msg[payload.size() + 3] = c1 & 0xFF;
        msg[payload.size() + 4] = c2 & 0xFF;
        return msg;
    }

    function _encodeId() {
        // Old-style: 15 x 0x2d ("---------------"). pyacaia uses Pyxis-style 0x30-0x34 only for Pyxis.
        var p = [0x2d, 0x2d, 0x2d, 0x2d, 0x2d, 0x2d, 0x2d, 0x2d, 0x2d, 0x2d, 0x2d, 0x2d, 0x2d, 0x2d, 0x2d];
        return _encode(MSG_IDENTIFY, p);
    }

    function _encodeNotifyRequest() {
        // 10-byte form (key=3,4 + setting=0x15,6) per original AcaiaBle.mc / btscale.
        var inner = [0, 1, 1, 2, 2, 5, 3, 4, 0x15, 6];
        var payload = new [inner.size() + 1]b;
        payload[0] = inner.size() + 1;
        for (var i = 0; i < inner.size(); i++) { payload[i + 1] = inner[i] & 0xFF; }
        return _encode(MSG_NOTIFY_REQUEST, payload);
    }

    function _encodeHeartbeat() {
        return _encode(MSG_HEARTBEAT, [2, 0]);
    }

    function _writeCmd(bytes) {
        if (cmdChar == null) { return; }
        try {
            cmdChar.requestWrite(bytes, {:writeType => Ble.WRITE_TYPE_DEFAULT});
        } catch (ex) {
            _dbg(96, "wr ex");
        }
    }

    // ---- Heartbeat ----

    function _startHeartbeat() {
        _stopHeartbeat();
        heartbeatTimer = new Timer.Timer();
        heartbeatTimer.start(method(:_heartbeatTick), HEARTBEAT_INTERVAL, true);
    }

    function _stopHeartbeat() {
        if (heartbeatTimer != null) {
            heartbeatTimer.stop();
            heartbeatTimer = null;
        }
    }

    function _heartbeatTick() as Void {
        if (state != ABLE_READY) { return; }
        try {
            _writeCmd(_encodeHeartbeat());
        } catch (ex) {
            _dbg(88, "hb err");
        }
    }

    // ---- Util ----

    function _startsWith(s, p) {
        if (s == null || p == null) { return false; }
        if (p.length() > s.length()) { return false; }
        return s.substring(0, p.length()).equals(p);
    }
}

class OverPourApp extends Application.AppBase {

    var storage;
    var recipes;
    var selectedRecipeIndex;
    var state;
    var countdownSeconds;
    var brewStep;
    var brewElapsed;
    var totalBrewElapsed;
    var drawdownElapsed;
    var drawdownStartOffset;
    var weightHistory;
    var acaiaHandler;
    var scaleMode;
    var scaleWeight;
    var reconnectTimer;
    var bleDebug;
    var bleStep;

    function initialize() {
        AppBase.initialize();
        storage = new Storage();
        selectedRecipeIndex = null;
        state = STATE_IDLE;
        countdownSeconds = 3;
        brewStep = null;
        brewElapsed = 0;
        totalBrewElapsed = 0;
        drawdownElapsed = 0;
        drawdownStartOffset = 0;
        weightHistory = [];
        acaiaHandler = null;
        scaleMode = SCALE_DISCONNECTED;
        scaleWeight = 0;
        reconnectTimer = null;
        bleDebug = "";
        bleStep = 0;
    }

    function onStart(s) {
        if (s == null) {
            recipes = storage.getRecipes();
            selectedRecipeIndex = storage.getActiveRecipeIndex();
        } else {
            recipes = s[:recipes];
            selectedRecipeIndex = s[:selectedRecipeIndex];
        }
        state = STATE_IDLE;
        scaleMode = SCALE_DISCONNECTED;
        scaleWeight = 0;
        bleDebug = "starting";
        bleStep = 1;
        countdownSeconds = 3;
        brewStep = null;
        brewElapsed = 0;
        totalBrewElapsed = 0;
        drawdownElapsed = 0;
        drawdownStartOffset = 0;
        weightHistory = [];
        acaiaHandler = new AcaiaBleHandler(self);
        // Defer start by one tick — gives BleDelegate.initialize() time to settle
        var t = new Timer.Timer();
        t.start(method(:_kickoff), 100, false);
    }

    function _kickoff() as Void {
        if (acaiaHandler != null) { acaiaHandler.start(); }
    }

    function onStop(s) {
        if (s != null) {
            s[:recipes] = recipes;
            s[:selectedRecipeIndex] = selectedRecipeIndex;
            s[:state] = state;
            s[:brewElapsed] = brewElapsed;
            s[:totalBrewElapsed] = totalBrewElapsed;
            s[:drawdownElapsed] = drawdownElapsed;
            s[:drawdownStartOffset] = drawdownStartOffset;
            s[:brewStep] = brewStep;
        }
        if (acaiaHandler != null) { acaiaHandler.stop(); }
        _stopReconnectTimer();
    }

    function getInitialView() {
        return [ new OverPourView(), new OverPourDelegate() ];
    }

    function _stopReconnectTimer() {
        if (reconnectTimer != null) {
            reconnectTimer.stop();
            reconnectTimer = null;
        }
    }

    function _scheduleReconnect() {
        _stopReconnectTimer();
        reconnectTimer = new Timer.Timer();
        reconnectTimer.start(method(:_reconnectTick), RECONNECT_INTERVAL, false);
    }

    function _reconnectTick() as Void {
        if (state == STATE_IDLE && scaleMode != SCALE_CONNECTED) {
            if (acaiaHandler != null) { acaiaHandler.start(); }
        }
    }

    // ---- Handler -> app callbacks ----

    function onScaleConnected() {
        scaleMode = SCALE_CONNECTED;
        _stopReconnectTimer();
        WatchUi.requestUpdate();
    }

    function onScaleDisconnected() {
        scaleMode = SCALE_DISCONNECTED;
        scaleWeight = 0;
        if (state == STATE_IDLE) { _scheduleReconnect(); }
        WatchUi.requestUpdate();
    }

    function onScaleWeight(weightGrams) {
        scaleWeight = weightGrams;
        WatchUi.requestUpdate();
    }

    function sampleWeight() {
        var step = brewStep;
        if (step == null) {
            return;
        }
        var weight;
        if (scaleMode == SCALE_CONNECTED) {
            weight = scaleWeight;
        } else {
            var recipe = recipes[selectedRecipeIndex];
            if (recipe == null) { return; }
            var cumulativeAtStart = 0;
            for (var i = 0; i < recipe.steps.size(); i++) {
                if (recipe.steps[i] == step) {
                    break;
                }
                if (recipe.steps[i].isPour() && recipe.steps[i].amount != null) {
                    cumulativeAtStart += recipe.steps[i].amount;
                }
            }
            if (step.isPour()) {
                var amount = 0;
                if (step.amount != null) {
                    amount = step.amount;
                }
                var pourPct = 0;
                if (step.duration > 0) {
                    pourPct = (brewElapsed * 1.0) / step.duration;
                }
                weight = cumulativeAtStart + pourPct * amount;
            } else {
                weight = cumulativeAtStart;
            }
        }
        weightHistory.add(weight);
    }
}

function getApp() {
    return Application.getApp();
}
