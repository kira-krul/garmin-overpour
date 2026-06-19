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
            var cumulativeAtStart = recipe.cumulativeWeightBefore(step);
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
