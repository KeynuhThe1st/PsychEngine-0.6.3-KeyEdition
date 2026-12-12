package editors;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.group.FlxGroup.FlxTypedGroup;
import editors.compat.EditorCompat;
import sys.FileSystem;
using StringTools;

/** Stage browser using the chart selector's scrolling menu layout. */
class StageSelectState extends MusicBeatState {
    var stages:Array<String>;
    var rows:FlxTypedGroup<Alphabet>;
    var selected = 0;
    var status:FlxText;

    public static function discover():Array<String> {
        var result:Array<String> = [];
        for (folder in EditorCompat.directoriesWithFile(Paths.getPreloadPath(), 'stages')) {
            for (file in FileSystem.readDirectory(folder)) {
                if (FileSystem.isDirectory(folder + file) || !file.endsWith('.json')) continue;
                var id = file.substr(0, file.length - 5);
                if (!result.contains(id)) result.push(id);
            }
        }
        result.sort(function(a, b) return Reflect.compare(a.toLowerCase(), b.toLowerCase()));
        return result;
    }

    override function create() {
        super.create();
        FlxG.mouse.visible = true;
        FlxG.camera.bgColor = 0xFF000000;
        var bg = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
        bg.color = 0xFF353535; add(bg);
        Paths.setCurrentLevel('shared');
        stages = discover();
        rows = new FlxTypedGroup<Alphabet>(); add(rows);
        var names = ['NEW STAGE'].concat(stages);
        for (i in 0...names.length) {
            var row = new Alphabet(90, 320, names[i], true);
            row.isMenuItem = true; row.targetY = i;
            if (row.width > 980) row.scaleX = 980 / row.width;
            if (i == 0) row.color = 0xFF29CD35;
            row.snapToPosition(); rows.add(row);
        }
        status = new FlxText(12, FlxG.height - 50, FlxG.width - 24,
            'Enter / Click: Open   |   Esc: Back   |   Save folder: ' + NewStageSubState.destination(), 16);
        status.font = Paths.font('vcr.ttf'); add(status);
        positionRows();
    }

    function positionRows() {
        for (i in 0...rows.length) {
            rows.members[i].targetY = i - selected;
            rows.members[i].alpha = i == selected ? 1 : 0.6;
        }
    }

    override function update(elapsed:Float) {
        if (subState != null) { super.update(elapsed); return; }
        var move = controls.UI_UP_P ? -1 : controls.UI_DOWN_P ? 1 : 0;
        if (FlxG.mouse.wheel != 0) move = FlxG.mouse.wheel > 0 ? -1 : 1;
        if (move != 0) {
            selected = (selected + move + rows.length) % rows.length;
            positionRows(); FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
        }
        if (controls.BACK) { MusicBeatState.switchState(new MasterEditorMenu()); return; }
        var accept = controls.ACCEPT;
        if (FlxG.mouse.justPressed) for (i in 0...rows.length) {
            if (FlxG.mouse.overlaps(rows.members[i])) {
                selected = i; positionRows(); accept = true; break;
            }
        }
        if (accept) {
            if (selected == 0) openSubState(new NewStageSubState());
            else try {
                var id = stages[selected - 1];
                var data = StageData.getStageFile(id);
                if (data == null) throw 'Stage file is missing.';
                LoadingState.loadAndSwitchState(new StageEditorState(id, data), false);
            } catch (e:Dynamic) { status.text = 'Could not open stage: ' + Std.string(e); }
        }
        super.update(elapsed);
    }
}
