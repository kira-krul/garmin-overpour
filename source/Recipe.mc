using Toybox.Application;

const STEP_TYPE_POUR = 0;
const STEP_TYPE_WAIT = 1;

function splitString(str, delimiter) {
    var result = [];
    var remaining = str;
    var delimLen = delimiter.length();
    while (true) {
        var pos = remaining.find(delimiter);
        if (pos == null) {
            result.add(remaining);
            break;
        }
        result.add(remaining.substring(0, pos));
        remaining = remaining.substring(pos + delimLen, null);
    }
    return result;
}

function trimString(str) {
    var start = 0;
    var end = str.length();
    while (start < end && str.substring(start, start + 1).equals(" ")) {
        start++;
    }
    while (end > start && str.substring(end - 1, end).equals(" ")) {
        end--;
    }
    if (start == 0 && end == str.length()) {
        return str;
    }
    return str.substring(start, end);
}

class Step {
    var type;
    var amount;
    var duration;

    function initialize(type, amount, duration) {
        self.type = type;
        self.amount = amount;
        self.duration = duration;
    }

    function toDict() {
        var result = {};
        result[:type] = type;
        if (type == STEP_TYPE_POUR) {
            result[:amount] = amount;
        }
        result[:duration] = duration;
        return result;
    }

    function fromDict(dict) {
        type = dict[:type];
        if (type == STEP_TYPE_POUR) {
            amount = dict[:amount];
        }
        duration = dict[:duration];
    }

    function isPour() {
        return type == STEP_TYPE_POUR;
    }

    function isWait() {
        return type == STEP_TYPE_WAIT;
    }

    function toStepsString() {
        if (type == STEP_TYPE_POUR) {
            return "P " + amount + "g " + duration + "s";
        }
        return "W " + duration + "s";
    }
}

class Recipe {
    var name;
    var steps;

    function initialize(name) {
        self.name = name;
        self.steps = [];
    }

    function addStep(step) {
        steps.add(step);
    }

    function toDict() {
        var result = {};
        result[:name] = name;
        var stepArray = [];
        for (var i = 0; i < steps.size(); i++) {
            stepArray.add(steps[i].toDict());
        }
        result[:steps] = stepArray;
        return result;
    }

    function fromDict(dict) {
        name = dict[:name];
        steps = [];
        var stepArray = dict[:steps];
        if (stepArray == null) {
            return;
        }
        for (var i = 0; i < stepArray.size(); i++) {
            var step = new Step(0, null, 0);
            step.fromDict(stepArray[i]);
            steps.add(step);
        }
    }

    function getTotalWeight() {
        var total = 0;
        for (var i = 0; i < steps.size(); i++) {
            if (steps[i].isPour()) {
                total += steps[i].amount;
            }
        }
        return total;
    }

    function getTotalDuration() {
        var total = 0;
        for (var i = 0; i < steps.size(); i++) {
            total += steps[i].duration;
        }
        return total;
    }

    function toStepsString() {
        var result = "";
        for (var i = 0; i < steps.size(); i++) {
            if (i > 0) {
                result += ".";
            }
            result += steps[i].toStepsString();
        }
        return result;
    }

    function parseSteps(stepsString) {
        steps = [];
        if (stepsString == null || stepsString.equals("")) {
            return;
        }
        var entries = splitString(stepsString, ".");
        for (var i = 0; i < entries.size(); i++) {
            var entry = trimString(entries[i]);
            if (entry.equals("")) {
                continue;
            }
            var fields = splitString(entry, " ");
            if (fields.size() < 2) {
                continue;
            }
            var type;
            var f0 = trimString(fields[0]);
            if (f0.equals("P")) {
                type = STEP_TYPE_POUR;
            } else if (f0.equals("W")) {
                type = STEP_TYPE_WAIT;
            } else {
                continue;
            }
            var amount = null;
            if (type == STEP_TYPE_POUR) {
                if (fields.size() < 3) {
                    continue;
                }
                var amountStr = trimString(fields[1]);
                amountStr = stripUnit(amountStr);
                amount = amountStr.toNumber();
                if (amount == null) {
                    amount = 0;
                }
            }
            var durField;
            if (type == STEP_TYPE_POUR) {
                if (fields.size() < 3) {
                    continue;
                }
                durField = trimString(fields[2]);
            } else {
                durField = trimString(fields[1]);
            }
            durField = stripUnit(durField);
            var duration = durField.toNumber();
            if (duration == null) {
                duration = 0;
            }
            steps.add(new Step(type, amount, duration));
        }
    }

    function stripUnit(s) {
        if (s == null) {
            return "";
        }
        var len = s.length();
        if (len > 1 && s.substring(len - 1, len).equals("s")) {
            return s.substring(0, len - 1);
        }
        if (len > 1 && s.substring(len - 1, len).equals("g")) {
            return s.substring(0, len - 1);
        }
        return s;
    }

    function cumulativeWeightBefore(step) {
        var total = 0;
        for (var i = 0; i < steps.size(); i++) {
            if (steps[i] == step) {
                break;
            }
            if (steps[i].isPour() && steps[i].amount != null) {
                total += steps[i].amount;
            }
        }
        return total;
    }

    function findNextStep(current) {
        if (current == null) { return null; }
        for (var i = 0; i < steps.size(); i++) {
            if (steps[i] == current) {
                if (i + 1 < steps.size()) { return steps[i + 1]; }
                return null;
            }
        }
        return null;
    }
}
