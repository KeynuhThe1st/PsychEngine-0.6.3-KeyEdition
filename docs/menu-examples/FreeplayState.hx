// A visual replacement using the engine's song/difficulty/launch controls.
var nameText;
var infoText;
var countText;
var panel;

function onCreate() {
    setDefaultVisible(false);
    var backdrop = new FlxSprite().makeGraphic(1280, 720, 0xFF101018);
    add(backdrop);
    var title = new FlxText(70, 55, 1140, "PIBBY: APOCALYPSE / FREEPLAY", 34);
    title.color = 0xFFE7649A;
    add(title);
    panel = new FlxSprite(70, 180).makeGraphic(1140, 290, 0xFF252535);
    add(panel);
    nameText = new FlxText(110, 235, 1060, "", 48);
    nameText.alignment = "center";
    add(nameText);
    infoText = new FlxText(110, 330, 1060, "", 22);
    infoText.alignment = "center";
    add(infoText);
    countText = new FlxText(70, 120, 1140, "", 22);
    add(countText);
    var help = new FlxText(70, 570, 1140,
        "UP / DOWN or WHEEL  Song     LEFT / RIGHT  Difficulty\nENTER  Play     SPACE  Preview     ESC  Back\nCTRL  Gameplay settings     RESET  Reset score", 20);
    add(help);
}

function onUpdatePost(elapsed) {
    if (songs.length == 0) {
        nameText.text = "No songs available";
        return;
    }
    var index = getSelected();
    nameText.text = songs[index].songName.toUpperCase();
    infoText.text = difficultyText.text + "\n" + scoreText.text;
    countText.text = "TRACK " + (index + 1) + " / " + songs.length;
}
