// OptionsSubState: options-menu substate starter.
// This engine currently opens options.OptionsState as a full state, so this
// filename is not loaded automatically. To customize the existing options
// menu, put these callbacks in mods/states/OptionsState.hx instead.
// If you add a MusicBeatSubstate class named OptionsSubState, this file will
// load automatically from mods/states/substates/OptionsSubState.hx.
// state and game refer to the owning screen. Native behavior runs by default.
// add() objects, tween() tweens and startTimer() timers are cleaned up automatically.

function onCreatePost() {
    // Runs after native creation, at the first update boundary.
    // Example visual marker (uncomment to test in the active script):
    // var label = new FlxText(16, 16, 600, "Options script loaded", 18);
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
