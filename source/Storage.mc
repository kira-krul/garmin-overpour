using Toybox.Application.Storage;
using Toybox.Application.Properties;

class Storage {
    const KEY_RECIPES = "recipes";

    function loadFromProperties() {
        var recipes = [];
        var keys = ["1", "2", "3", "custom"];
        for (var i = 0; i < keys.size(); i++) {
            var key = keys[i];
            var r = new Recipe(Properties.getValue("recipe" + key + "Name"));
            r.parseSteps(Properties.getValue("recipe" + key + "Steps"));
            recipes.add(r);
        }
        return recipes;
    }

    function getRecipes() {
        var array = Storage.getValue(KEY_RECIPES);
        if (array == null) {
            return loadFromProperties();
        }

        var result = [];
        for (var i = 0; i < array.size(); i++) {
            var recipe = new Recipe("");
            recipe.fromDict(array[i]);
            result.add(recipe);
        }

        var propsRecipes = loadFromProperties();
        if (propsRecipes.size() != result.size()) {
            return propsRecipes;
        }

        for (var i = 0; i < propsRecipes.size(); i++) {
            if (!propsRecipes[i].name.equals(result[i].name)) {
                return propsRecipes;
            }
            if (result[i].steps.size() != propsRecipes[i].steps.size()) {
                return propsRecipes;
            }
        }

        return result;
    }

    function saveRecipes(recipes) {
        var array = [];
        for (var i = 0; i < recipes.size(); i++) {
            array.add(recipes[i].toDict());
        }
        Storage.setValue(KEY_RECIPES, array);
    }

    function getActiveRecipeIndex() {
        var idx = Properties.getValue("activeRecipe");
        if (idx == null) {
            return 0;
        }
        return idx;
    }

    function getActiveRecipe() {
        var recipes = getRecipes();
        var idx = getActiveRecipeIndex();
        if (idx < 0 || idx >= recipes.size()) {
            return null;
        }
        return recipes[idx];
    }
}
