// Runtime HScript: edit this file and re-enter Main Menu. No rebuild needed.
var labels = [];
var choices = ["freeplay", "credits", "options"];
var selected = 0;
var leaving = false;

function onCreate() {
    setDefaultVisible(false);
    var backdrop = new FlxSprite().makeGraphic(1280, 720, 0xFF101018);
    backdrop.scrollFactor.set(0, 0);
    add(backdrop);
    var band = new FlxSprite(0, 175).makeGraphic(1280, 4, 0xFFE7649A);
    band.scrollFactor.set(0, 0);
    add(band);
    var title = new FlxText(70, 65, 1140, "PIBBY: APOCALYPSE", 58);
    title.color = 0xFFF2EEF5;
    title.scrollFactor.set(0, 0);
    add(title);
    var names = ["FREEPLAY", "CREDITS", "OPTIONS"];
    for (i in 0...names.length) {
        var label = new FlxText(100, 250 + i * 105, 1050, names[i], 46);
        label.scrollFactor.set(0, 0);
        add(label);
        labels.push(label);
    }
    var help = new FlxText(70, 660, 1140, "UP / DOWN  Select     ENTER  Open     Mouse  Select & open", 20);
    help.scrollFactor.set(0, 0);
    add(help);
    refresh();
}

function refresh() {
    for (i in 0...labels.length) labels[i].color = i == selected ? 0xFFE7649A : 0xFF777787;
}

function onUpdate(elapsed) {
    if (leaving) return Function_Stop;
    if (controls.UI_UP_P) selected = (selected + choices.length - 1) % choices.length;
    if (controls.UI_DOWN_P) selected = (selected + 1) % choices.length;
    var clicked = false;
    if (FlxG.mouse.justMoved || FlxG.mouse.justPressed) {
        for (i in 0...labels.length) {
            if (FlxG.mouse.overlaps(labels[i])) {
                selected = i;
                clicked = FlxG.mouse.justPressed;
            }
        }
    }
    refresh();
    if (controls.ACCEPT || clicked) {
        leaving = true;
        FlxG.sound.play(Paths.sound("confirmMenu"));
        openMenu(choices[selected]);
    }
    // Let the engine handle Back to its title screen.
    if (controls.BACK) return Function_Continue;
    return Function_Stop;
}
