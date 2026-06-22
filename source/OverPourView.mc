using Toybox.WatchUi;
using Toybox.Graphics;

class OverPourView extends WatchUi.View {

    function initialize() {
        View.initialize();
    }

    function onLayout(dc) {
        setLayout(Rez.Layouts.MainLayout(dc));
    }

    function onShow() {
    }

    function onUpdate(dc) {
        var app = getApp();
        var width = dc.getWidth();
        var height = dc.getHeight();

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        try {
            if (app.state == STATE_COUNTDOWN) {
                drawCountdown(dc, width, height);
            }
            else if (app.state == STATE_BREW || app.state == STATE_PAUSED) {
                drawBrew(dc, width, height);
            }
            else if (app.state == STATE_DRAWDOWN) {
                drawDrawdown(dc, width, height);
            }
            else if (app.state == STATE_DONE) {
                drawDone(dc, width, height);
            }
            else {
                drawIdle(dc, width, height);
            }
        } catch (ex) {
            app.bleDebug = "draw:" + ex.getErrorMessage();
            app.bleStep = 72;
            dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_BLACK);
            dc.drawText(width / 2, height / 2, Graphics.FONT_XTINY, app.bleDebug, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    function drawIdle(dc, width, height) {
        var app = getApp();

        if (app.selectedRecipeIndex == null) {
            drawIdleNoRecipe(dc, width, height);
            return;
        }

        var recipe = app.recipes[app.selectedRecipeIndex];

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.drawText(
            width / 2,
            height / 2 - 45,
            Graphics.FONT_MEDIUM,
            recipe.name,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        if (app.scaleMode == SCALE_CONNECTED) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
            dc.drawText(
                width / 2,
                height / 2 + 25,
                Graphics.FONT_SMALL,
                "Scale connected: " + _fmt1(app.scaleWeight) + "g",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
        }

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
        dc.drawText(
            15,
            height / 2,
            Graphics.FONT_XTINY,
            "Recipe",
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
        dc.drawText(
            width - 25,
            50,
            Graphics.FONT_XTINY,
            WatchUi.loadResource(Rez.Strings.StartBrew),
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        if (app.scaleMode == SCALE_CONNECTED) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
            dc.drawText(
                30,
                height - 55,
                Graphics.FONT_XTINY,
                "Connected",
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
            );
        } else {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
            dc.drawText(
                30,
                height - 55,
                Graphics.FONT_XTINY,
                WatchUi.loadResource(Rez.Strings.ConnectScale),
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
            );
        }

        if (app.bleDebug != "") {
            dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_BLACK);
            dc.drawText(
                width / 2,
                height / 2 + 40,
                Graphics.FONT_XTINY,
                app.bleDebug,
                Graphics.TEXT_JUSTIFY_CENTER
            );
        }
    }

    function drawIdleNoRecipe(dc, width, height) {
        var app = getApp();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.drawText(
            width / 2,
            height / 2 - 20,
            Graphics.FONT_LARGE,
            WatchUi.loadResource(Rez.Strings.AppName),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
        dc.drawText(
            15,
            height / 2,
            Graphics.FONT_XTINY,
            "Recipe",
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
        dc.drawText(
            width - 25,
            50,
            Graphics.FONT_XTINY,
            WatchUi.loadResource(Rez.Strings.StartBrew),
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
        dc.drawText(
            width / 2,
            height / 2 + 10,
            Graphics.FONT_TINY,
            WatchUi.loadResource(Rez.Strings.SelectRecipe),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        if (app.bleDebug != "") {
            dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_BLACK);
            dc.drawText(
                width / 2,
                height / 2 + 40,
                Graphics.FONT_XTINY,
                app.bleDebug,
                Graphics.TEXT_JUSTIFY_CENTER
            );
        }
    }

    function drawDrawdown(dc, width, height) {
        var app = getApp();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.drawText(
            width / 2,
            height / 2 - 30,
            Graphics.FONT_LARGE,
            "Drawdown",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        dc.drawText(
            width / 2,
            height / 2 + 10,
            Graphics.FONT_LARGE,
            _fmtTime(app.drawdownStartOffset + app.drawdownElapsed),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
        dc.drawText(
            width / 2,
            height / 2 + 40,
            Graphics.FONT_TINY,
            "Press SELECT to finish",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    function drawCountdown(dc, width, height) {
        var app = getApp();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.drawText(
            width / 2,
            height / 2 - 30,
            Graphics.FONT_LARGE,
            WatchUi.loadResource(Rez.Strings.GetReady),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        dc.drawText(
            width / 2,
            height / 2 + 20,
            Graphics.FONT_LARGE,
            app.countdownSeconds,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    function drawDone(dc, width, height) {
        var app = getApp();
        var recipe = app.recipes[app.selectedRecipeIndex];
        var maxWeight = app.scaleMode == SCALE_CONNECTED ? app.peakWeight : recipe.getTotalWeight();

        var plotW = 150;
        var plotH = 80;
        var padTop = 5;
        var padLeft = 30;
        var padRight = 20;
        var padBottom = 25;
        var totalW = plotW + padLeft + padRight;

        var originX = (width - totalW) / 2 + padLeft;
        var originY = height / 2 - 5;
        var plotBottom = originY + plotH;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.drawText(
            width / 2,
            originY - 50,
            Graphics.FONT_LARGE,
            WatchUi.loadResource(Rez.Strings.BrewComplete),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
        dc.drawText(
            width / 2,
            originY - 20,
            Graphics.FONT_SMALL,
            _fmtTime(app.totalBrewElapsed + app.drawdownElapsed),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        drawGraph(dc, originX, originY, plotW, plotH, app.weightHistory, maxWeight, app.totalBrewElapsed + app.drawdownElapsed);
    }

    function drawGraph(dc, ox, oy, plotW, plotH, history, maxWeight, totalTime) {
        var n = history.size();
        if (n < 2 || maxWeight <= 0 || totalTime <= 0) {
            return;
        }

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
        dc.setPenWidth(1);
        dc.drawLine(ox, oy, ox, oy + plotH);
        dc.drawLine(ox, oy + plotH, ox + plotW, oy + plotH);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.setPenWidth(2);
        for (var i = 0; i < n - 1; i++) {
            var w1 = history[i];
            if (w1 == null) { w1 = 0; }
            var w2 = history[i + 1];
            if (w2 == null) { w2 = 0; }
            var x1 = ox + (i * 1.0 / totalTime) * plotW;
            var y1 = oy + plotH - (w1 * 1.0 / maxWeight) * plotH;
            var x2 = ox + ((i + 1) * 1.0 / totalTime) * plotW;
            var y2 = oy + plotH - (w2 * 1.0 / maxWeight) * plotH;
            dc.drawLine(x1, y1, x2, y2);
        }

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_BLACK);
        dc.setPenWidth(1);
        dc.drawText(
            ox - 4,
            oy + 2,
            Graphics.FONT_XTINY,
            maxWeight.toLong() + "g",
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER
        );
        dc.drawText(
            ox - 4,
            oy + plotH - 15,
            Graphics.FONT_XTINY,
            "0g",
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER
        );
        dc.drawText(
            ox + 12,
            oy + plotH + 4,
            Graphics.FONT_XTINY,
            _fmtTime(0),
            Graphics.TEXT_JUSTIFY_CENTER
        );
        dc.drawText(
            ox + plotW - 23,
            oy + plotH + 4,
            Graphics.FONT_XTINY,
            _fmtTime(totalTime),
            Graphics.TEXT_JUSTIFY_CENTER
        );
    }

    function drawBrew(dc, width, height) {
        var app = getApp();
        var step = app.brewStep;

        if (step == null) {
            return;
        }

        var elapsed = app.brewElapsed;
        var remaining = step.duration - elapsed;
        if (remaining < 0) {
            remaining = 0;
        }
        var timeProgress = 0;
        if (step.duration > 0) {
            timeProgress = (elapsed * 1.0) / step.duration;
        }

        if (app.state == STATE_PAUSED) {
            drawPaused(dc, width, height);
            return;
        }

        if (step.isPour()) {
            drawBrewPour(dc, width, height, step, elapsed, remaining, timeProgress);
        }
        else {
            drawBrewWait(dc, width, height, step, elapsed, remaining, timeProgress);
        }
    }

    function drawPaused(dc, width, height) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.drawText(
            width / 2,
            height / 2 - 10,
            Graphics.FONT_LARGE,
            "Paused",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    function drawBrewPour(dc, width, height, step, elapsed, remaining, timeProgress) {
        var app = getApp();
        var recipe = app.recipes[app.selectedRecipeIndex];
        var amount = 0;
        if (step.amount != null) {
            amount = step.amount;
        }
        var rate = 0;
        if (step.duration > 0) {
            rate = (amount * 1.0) / step.duration;
        }

        var cumulativeAtStart = recipe.cumulativeWeightBefore(step);
        var target = cumulativeAtStart + amount;

        // Use scale weight if connected, otherwise estimated
        var currentWeight;
        if (app.scaleMode == SCALE_CONNECTED) {
            currentWeight = app.scaleWeight;
        } else {
            var pourPct = 0;
            if (step.duration > 0) {
                pourPct = (elapsed * 1.0) / step.duration;
            }
            currentWeight = cumulativeAtStart + pourPct * amount;
        }

        var pourBg = Graphics.createColor(255, 255, 200, 130);
        var pourFill = Graphics.createColor(255, 230, 130, 60);
        var totalWeight = recipe.getTotalWeight();
        if (totalWeight == null) { totalWeight = 0; }
        var cw = currentWeight;
        if (cw == null) { cw = 0; }
        var weightProgress = 0;
        if (totalWeight > 0) {
            weightProgress = cw * 1.0 / totalWeight;
            if (weightProgress > 1.0) { weightProgress = 1.0; }
        }
        var stepLineProgress = 0;
        if (totalWeight > 0) {
            stepLineProgress = target * 1.0 / totalWeight;
            if (stepLineProgress > 1.0) { stepLineProgress = 1.0; }
        }
        drawBrewBackground(dc, width, height, pourBg, timeProgress, Graphics.COLOR_DK_RED, pourFill, weightProgress, stepLineProgress);

        // Yellow pour progress ring if scale connected
        if (app.scaleMode == SCALE_CONNECTED) {
            var pourProgress = 0;
            if (amount > 0) {
                var poured = currentWeight - cumulativeAtStart;
                if (poured < 0) {
                    poured = 0;
                }
                pourProgress = poured / amount;
                if (pourProgress > 1.0) {
                    pourProgress = 1.0;
                }
            }
            drawPourProgress(dc, width / 2, height / 2, width / 2 - 12, pourProgress);
        }

        dc.setColor(Graphics.COLOR_BLACK, pourBg);
        dc.drawText(
            width / 2,
            height / 2 - 40,
            Graphics.FONT_LARGE,
            WatchUi.loadResource(Rez.Strings.PourLabel),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        var amountLine = _fmt1(currentWeight) + "g • " + target.toLong() + "g";
        dc.drawText(
            width / 2,
            height / 2 - 15,
            Graphics.FONT_SMALL,
            amountLine,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        var timeLine = remaining.toLong() + "s • " + rate.toLong() + "g/s";
        dc.drawText(
            width / 2,
            height / 2 + 10,
            Graphics.FONT_TINY,
            timeLine,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    function drawBrewWait(dc, width, height, step, elapsed, remaining, timeProgress) {
        var app = getApp();
        var recipe = app.recipes[app.selectedRecipeIndex];
        var nextStep = recipe.findNextStep(step);

        // Use scale weight if connected, otherwise estimated
        var total;
        if (app.scaleMode == SCALE_CONNECTED) {
            total = app.scaleWeight;
        } else {
            total = recipe.cumulativeWeightBefore(step);
        }

        var waitBg = Graphics.createColor(255, 170, 255, 170);
        var waitFill = Graphics.createColor(255, 80, 200, 80);
        var totalWeight = recipe.getTotalWeight();
        if (totalWeight == null) { totalWeight = 0; }
        if (total == null) { total = 0; }
        var weightProgress = 0;
        if (totalWeight > 0) {
            weightProgress = total * 1.0 / totalWeight;
            if (weightProgress > 1.0) { weightProgress = 1.0; }
        }
        var nextLineProgress = 0;
        if (nextStep != null && nextStep.isPour() && totalWeight > 0) {
            var nextCumulative = recipe.cumulativeWeightBefore(nextStep);
            var nextAmount = 0;
            if (nextStep.amount != null) { nextAmount = nextStep.amount; }
            var nextTarget = nextCumulative + nextAmount;
            nextLineProgress = nextTarget * 1.0 / totalWeight;
            if (nextLineProgress > 1.0) { nextLineProgress = 1.0; }
        }
        drawBrewBackground(dc, width, height, waitBg, timeProgress, Graphics.COLOR_DK_GREEN, waitFill, weightProgress, nextLineProgress);

        dc.setColor(Graphics.COLOR_BLACK, waitBg);
        dc.drawText(
            width / 2,
            height / 2 - 40,
            Graphics.FONT_LARGE,
            WatchUi.loadResource(Rez.Strings.WaitLabel),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        if (nextStep != null && nextStep.isPour()) {
            var nextAmount = 0;
            if (nextStep.amount != null) {
                nextAmount = nextStep.amount;
            }
            var nextDur = 0;
            if (nextStep.duration > 0) {
                nextDur = nextStep.duration.toLong();
            }

            var waitLine = _fmt1(total) + "g • " + nextAmount.toLong() + "g/" + nextDur + "s";
            dc.drawText(
                width / 2,
                height / 2 - 15,
                Graphics.FONT_SMALL,
                waitLine,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
        }
        else {
            var weightLine = _fmt1(total) + "g";
            dc.drawText(
                width / 2,
                height / 2 - 15,
                Graphics.FONT_SMALL,
                weightLine,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
        }

        var timeLine = remaining.toLong() + "s";
        dc.drawText(
            width / 2,
            height / 2 + 10,
            Graphics.FONT_TINY,
            timeLine,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    function drawBrewBackground(dc, width, height, bgColor, progress, barColor, fillColor, weightProgress, lineProgress) {
        var cx = width / 2;
        var cy = height / 2;
        var radius = width / 2;

        dc.setColor(bgColor, Graphics.COLOR_BLACK);
        dc.fillCircle(cx, cy, radius);

        if (fillColor != null) {
            drawWeightBar(dc, cx, cy, radius, fillColor, weightProgress, lineProgress);
        }

        drawCircularProgress(dc, cx, cy, radius, progress, barColor);
    }

    function drawWeightBar(dc, cx, cy, radius, fillColor, weightProgress, lineProgress) {
        var barBottom = cy + radius;
        var barTop = cy - radius;
        var barWidth = radius * 2;
        var barLeft = cx - radius;

        if (weightProgress > 0) {
            var fillHeight = (weightProgress * (barBottom - barTop)).toNumber();
            var fillTop = barBottom - fillHeight;
            dc.setColor(fillColor, Graphics.COLOR_BLACK);
            dc.fillRectangle(barLeft, fillTop, barWidth, fillHeight);
        }

        if (lineProgress > 0 && lineProgress <= 1.0) {
            var lineY = (barBottom - (lineProgress * (barBottom - barTop)).toNumber());
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawLine(barLeft, lineY, cx + radius, lineY);
        }
    }

    function drawCircularProgress(dc, cx, cy, radius, progress, color) {
        if (progress <= 0.01) {
            return;
        }

        var arcRadius = radius - 6;
        var startAngle = 270;
        var endAngle = startAngle + (progress * 360);

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(6);
        dc.drawArc(cx, cy, arcRadius, Graphics.ARC_CLOCKWISE, startAngle, endAngle);
    }

    function drawPourProgress(dc, cx, cy, radius, progress) {
        if (progress <= 0.01) {
            return;
        }

        var arcRadius = radius - 14;
        var startAngle = 270;
        var endAngle = startAngle + (progress * 360);

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(4);
        dc.drawArc(cx, cy, arcRadius, Graphics.ARC_CLOCKWISE, startAngle, endAngle);
    }

    function _fmtTime(totalSeconds) {
        if (totalSeconds == null) { totalSeconds = 0; }
        var totalSecs = Math.floor(totalSeconds * 1.0);
        var mins = Math.floor(totalSecs / 60);
        var secs = totalSecs - mins * 60;
        var mStr = mins.toLong();
        var sStr = secs.toLong();
        if (secs < 10) {
            sStr = "0" + secs.toLong();
        }
        return mStr + ":" + sStr;
    }

    function _fmt1(v) {
        if (v == null) { v = 0; }
        var neg = false;
        if (v < 0) { neg = true; v = -v; }
        var r = Math.round(v * 10);
        var whole = Math.floor(r / 10);
        var frac = r - whole * 10;
        var s = whole.toLong() + "." + frac.toLong();
        if (neg) { s = "-" + s; }
        return s;
    }

    function onHide() {
    }
}
