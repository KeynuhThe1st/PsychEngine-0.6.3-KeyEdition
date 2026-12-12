// GameplayChangersSubstate: Freeplay gameplay modifiers.
// Loaded from mods/states/substates/GameplayChangersSubstate.hx.
// state and game refer to this substate. Native behavior runs by default.
// add() objects, tween() tweens and startTimer() timers are cleaned up automatically.

function onCreatePost() {
    // Runs after native creation, at the first update boundary.
    // Example visual marker (uncomment to test):
    // var label = new FlxText(16, 16, 600, "GameplayChangersSubstate script loaded", 18);
    // label.scrollFactor.set();
    // add(label);
}

function onUpdate(elapsed) {
    // Return Function_Stop only when replacing the entire native update.
}

function onUpdatePost(elapsed) {
    // Apply styling here when native updates overwrite a property.
}

function onDestroy() {
    // Clean up any resources created outside the script helpers.
}
