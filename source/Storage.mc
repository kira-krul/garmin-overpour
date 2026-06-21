using Toybox.Application.Storage;
using Toybox.Application.Properties;

class Storage {
    const KEY_RECIPES = "recipes";

    function loadFromProperties() {
        var recipes = [];

        var r1 = new Recipe(Properties.getValue("recipe1Name"));
        r1.parseSteps(Properties.getValue("recipe1Steps"));
        recipes.add(r1);

        var r2 = new Recipe(Properties.getValue("recipe2Name"));
        r2.parseSteps(Properties.getValue("recipe2Steps"));
        recipes.add(r2);

        var r3 = new Recipe(Properties.getValue("recipe3Name"));
        r3.parseSteps(Properties.getValue("recipe3Steps"));
        recipes.add(r3);

        var rc = new Recipe(Properties.getValue("customRecipeName"));
        rc.parseSteps(Properties.getValue("customRecipeSteps"));
        recipes.add(rc);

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
