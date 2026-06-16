using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Timer;
using Toybox.Attention;

class OverPourDelegate extends WatchUi.BehaviorDelegate {

    var countdownTimer;
    var brewTimer;
    var prepTimer;
    var backlightTimer;
    var prepCount;
    var tickCount;

    function initialize() {
        BehaviorDelegate.initialize();
        countdownTimer = null;
        brewTimer = null;
        prepTimer = null;
        backlightTimer = null;
        prepCount = 0;
        tickCount = 0;
    }

    function onSelect() {
        var app = getApp();

        if (app.state == STATE_IDLE) {
            if (app.selectedRecipeIndex != null) {
                startCountdown();
            } else {
                showRecipeMenu();
            }
            return true;
        }

        if (app.state == STATE_BREW) {
            pauseBrew();
            return true;
        }

        if (app.state == STATE_PAUSED) {
            resumeBrew();
            return true;
        }

        if (app.state == STATE_DRAWDOWN) {
            stopDrawdown();
            app.state = STATE_DONE;
            WatchUi.requestUpdate();
            return true;
        }

        if (app.state == STATE_DONE) {
            stopBacklight();
            app.state = STATE_IDLE;
            WatchUi.requestUpdate();
            return true;
        }

        WatchUi.requestUpdate();
        return true;
    }

    function onBack() {
        var app = getApp();

        if (app.state == STATE_COUNTDOWN) {
            stopCountdown();
            stopBacklight();
            app.state = STATE_IDLE;
            WatchUi.requestUpdate();
            return true;
        }

        if (app.state == STATE_BREW || app.state == STATE_PAUSED) {
            stopBrew();
            app.state = STATE_IDLE;
            WatchUi.requestUpdate();
            return true;
        }

        if (app.state == STATE_DRAWDOWN) {
            stopDrawdown();
            stopBacklight();
            app.state = STATE_IDLE;
            WatchUi.requestUpdate();
            return true;
        }

        if (app.state == STATE_DONE) {
            stopBacklight();
            app.state = STATE_IDLE;
            WatchUi.requestUpdate();
            return true;
        }

        return false;
    }

    function onKey(keyEvent) {
        if (keyEvent.getKey() == WatchUi.KEY_UP) {
            showRecipeMenu();
            return true;
        }
        return false;
    }

    // ---- Brew ----

    function startCountdown() {
        var app = getApp();

        app.state = STATE_COUNTDOWN;
        app.countdownSeconds = 3;
        WatchUi.requestUpdate();

        lightVibrate();
        startBacklight();

        countdownTimer = new Timer.Timer();
        countdownTimer.start(method(:countdownTick), 1000, true);
    }

    function countdownTick() as Void {
        var app = getApp();

        app.countdownSeconds -= 1;

        if (app.countdownSeconds > 0) {
            lightVibrate();
            WatchUi.requestUpdate();
        }
        else {
            stopCountdown();
            startBrew();
        }
    }

    function stopCountdown() {
        if (countdownTimer != null) {
            countdownTimer.stop();
            countdownTimer = null;
        }
    }

    function startBrew() {
        var app = getApp();

        var recipe = app.recipes[app.selectedRecipeIndex];
        var step = recipe.steps[0];

        app.brewStep = step;
        app.brewElapsed = 0;
        app.state = STATE_BREW;
        prepCount = 0;
        tickCount = 0;
        WatchUi.requestUpdate();

        strongVibrate();

        if (app.scaleMode == SCALE_CONNECTED && app.acaiaHandler != null) {
            app.acaiaHandler.tare();
        }

        brewTimer = new Timer.Timer();
        brewTimer.start(method(:brewTick), 100, true);
    }

    function pauseBrew() {
        var app = getApp();
        app.state = STATE_PAUSED;

        if (brewTimer != null) {
            brewTimer.stop();
            brewTimer = null;
        }

        startBacklight();
        WatchUi.requestUpdate();
    }

    function resumeBrew() {
        var app = getApp();
        app.state = STATE_BREW;
        WatchUi.requestUpdate();

        brewTimer = new Timer.Timer();
        brewTimer.start(method(:brewTick), 100, true);
    }

    function brewTick() as Void {
        var app = getApp();
        try {
            if (app.state == STATE_DRAWDOWN) {
                app.drawdownElapsed += 1;
                app.sampleWeight();
                WatchUi.requestUpdate();
                return;
            }

            app.brewElapsed += 0.1;
            app.totalBrewElapsed += 0.1;
            tickCount++;
            if (tickCount >= 10) {
                tickCount = 0;
                app.sampleWeight();
            }
            checkPrepAlert(app);
            if (app.brewElapsed >= app.brewStep.duration) {
                advanceStep();
            } else {
                WatchUi.requestUpdate();
            }
        } catch (ex) {
            var msg = ex == null ? "null" : ex.getErrorMessage();
            app.bleDebug = "brewTick:" + msg;
            app.bleStep = 70;
            WatchUi.requestUpdate();
        }
    }

    function checkPrepAlert(app) {
        if (app.brewStep == null) { return; }
        var rem = app.brewStep.duration - app.brewElapsed;
        var nextStep = findNextStep(app, app.brewStep);
        if (nextStep == null || !nextStep.isPour()) { return; }
        if (prepCount < 1 && rem <= 3.0 && rem > 2.9) {
            lightVibrate(); prepCount = 1;
        } else if (prepCount < 2 && rem <= 2.0 && rem > 1.9) {
            lightVibrate(); prepCount = 2;
        } else if (prepCount < 3 && rem <= 1.0 && rem > 0.9) {
            lightVibrate(); prepCount = 3;
        }
    }

    function findNextStep(app, current) {
        if (current == null || app.recipes == null || app.selectedRecipeIndex == null) { return null; }
        var recipe = app.recipes[app.selectedRecipeIndex];
        for (var i = 0; i < recipe.steps.size(); i++) {
            if (recipe.steps[i] == current) {
                if (i + 1 < recipe.steps.size()) { return recipe.steps[i + 1]; }
                return null;
            }
        }
        return null;
    }

    function advanceStep() {
        var app = getApp();
        try {
            var recipe = app.recipes[app.selectedRecipeIndex];
            var current = app.brewStep;

            var nextStep = null;
            for (var i = 0; i < recipe.steps.size(); i++) {
                if (recipe.steps[i] == current) {
                    if (i + 1 < recipe.steps.size()) {
                        nextStep = recipe.steps[i + 1];
                    }
                    break;
                }
            }

            if (nextStep == null) {
                stopBrew();
                startDrawdown();
                return;
            }

            app.brewStep = nextStep;
            app.brewElapsed = 0;
            prepCount = 0;

            strongVibrate();
            WatchUi.requestUpdate();
        } catch (ex) {
            var msg = ex == null ? "null" : ex.getErrorMessage();
            app.bleDebug = "advance:" + msg;
            app.bleStep = 71;
            WatchUi.requestUpdate();
        }
    }

    function stopBrew() {
        if (brewTimer != null) {
            brewTimer.stop();
            brewTimer = null;
        }
        prepCount = 0;
        stopBacklight();
    }

    function startDrawdown() {
        var app = getApp();
        app.state = STATE_DRAWDOWN;
        app.drawdownElapsed = 0;
        app.drawdownStartOffset = app.totalBrewElapsed;
        strongVibrate();
        startBacklight();
        WatchUi.requestUpdate();

        brewTimer = new Timer.Timer();
        brewTimer.start(method(:brewTick), 1000, true);
    }

    function stopDrawdown() {
        if (brewTimer != null) {
            brewTimer.stop();
            brewTimer = null;
        }
    }

    function lightVibrate() {
        if (Attention has :vibrate) {
            Attention.vibrate([
                new Attention.VibeProfile(25, 100),
                new Attention.VibeProfile(0, 100)
            ]);
        }
    }

    function lightVibrate3() {
        if (Attention has :vibrate) {
            Attention.vibrate([
                new Attention.VibeProfile(25, 100),
                new Attention.VibeProfile(0, 300),
                new Attention.VibeProfile(25, 100),
                new Attention.VibeProfile(0, 300),
                new Attention.VibeProfile(25, 100),
                new Attention.VibeProfile(0, 100)
            ]);
        }
    }

    function strongVibrate() {
        if (Attention has :vibrate) {
            Attention.vibrate([
                new Attention.VibeProfile(75, 200),
                new Attention.VibeProfile(0, 100)
            ]);
        }
    }

    function startBacklight() {
        stopBacklight();
        if (Attention has :backlight) {
            Attention.backlight(true);
            backlightTimer = new Timer.Timer();
            backlightTimer.start(method(:backlightTick), 5000, true);
        }
    }

    function stopBacklight() {
        if (backlightTimer != null) {
            backlightTimer.stop();
            backlightTimer = null;
        }
        if (Attention has :backlight) {
            Attention.backlight(false);
        }
    }

    function keepBacklightOn() {
        if (Attention has :backlight) {
            Attention.backlight(true);
        }
    }

    function backlightTick() as Void {
        keepBacklightOn();
    }

    function showRecipeMenu() {
        var app = getApp();
        var recipes = app.recipes;

        var focusIndex = 0;
        if (app.selectedRecipeIndex != null) {
            focusIndex = app.selectedRecipeIndex;
        }

        var menu = new WatchUi.CheckboxMenu({:title => Rez.Strings.RecipeMenuTitle, :focus => focusIndex});

        for (var i = 0; i < recipes.size(); i++) {
            var checked = (i == app.selectedRecipeIndex);
            var item = new WatchUi.CheckboxMenuItem(
                recipes[i].name,
                null,
                i,
                checked,
                null
            );
            menu.addItem(item);
        }

        var delegate = new RecipeMenuDelegate();
        WatchUi.pushView(menu, delegate, WatchUi.SLIDE_IMMEDIATE);
    }

    function onDestroy() {
        stopCountdown();
        stopBrew();
        stopDrawdown();
        stopBacklight();
    }
}
