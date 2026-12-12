package editors;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxGradient;
import editors.ui.PsychUIButton;
import editors.ui.PsychUIInputText;
import editors.compat.EditorCompat;
import sys.FileSystem;
import sys.io.File;
import haxe.Json;
using StringTools;

class NewDifficultySubState extends MusicBeatSubstate {
    var songId:String;
    var templatePath:String;
    var difficulties:Array<String>;
    var template:Song.SwagSong;
    var difficultyInput:PsychUIInputText;
    var stageInput:PsychUIInputText;
    var speedInput:PsychUIInputText;
    var status:FlxText;
    var left:Float;
    var top:Float;

    public function new(songId:String, templatePath:String, difficulties:Array<String>) {
        super();
        this.songId = songId;
        this.templatePath = templatePath;
        this.difficulties = difficulties;
    }

    function label(x:Float, y:Float, value:String, size:Int = 16):FlxText {
        var text = new FlxText(left + x, top + y, 610 - x, value, size);
        text.font = Paths.font('vcr.ttf'); add(text); return text;
    }

    override function create() {
        super.create();
        EditorCompat.toggleVolumeKeys(false);
        add(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xBB000000));
        left = (FlxG.width - 650) / 2; top = (FlxG.height - 280) / 2;
        var panel = FlxGradient.createGradientFlxSprite(650, 280, [0xFF38004F, 0xFF100019]);
        panel.setPosition(left, top); add(panel);
        add(new FlxSprite(left, top).makeGraphic(650, 30, 0xFF403D44));
        label(20, 6, 'Creating New Chart');
        label(20, 47, 'Chart Info', 28);
        label(20, 92, 'Difficulty Name');
        label(245, 92, 'Stage');
        label(450, 92, 'Scroll Speed');
        difficultyInput = new PsychUIInputText(left + 20, top + 116, 200, 'difficulty', 18);
        stageInput = new PsychUIInputText(left + 245, top + 116, 180, 'stage', 18);
        speedInput = new PsychUIInputText(left + 450, top + 116, 95, '1', 18);
        add(difficultyInput); add(stageInput); add(speedInput);
        status = label(20, 164, 'Creates an empty chart using this song\'s audio and timing.', 14);
        try {
            template = EditorCompat.parseJSON(File.getContent(templatePath));
            stageInput.text = template.stage == null ? 'stage' : template.stage;
            speedInput.text = Std.string(template.speed);
        } catch (e:Dynamic) { status.text = 'Could not read song: ' + Std.string(e); }
        add(new PsychUIButton(left + 350, top + 227, 'Cancel', close, 125, 32));
        add(new PsychUIButton(left + 495, top + 227, 'Create', createChart, 135, 32));
    }

    function createChart() {
        try {
            if (template == null) throw 'The source chart could not be loaded.';
            var difficulty = difficultyInput.text.trim().toLowerCase();
            if (!~/^[a-z0-9][a-z0-9_-]*$/.match(difficulty)) throw 'Use letters, numbers, hyphens or underscores for the difficulty.';
            if (difficulties.indexOf(difficulty) >= 0) throw 'That difficulty already exists.';
            var speed = Std.parseFloat(speedInput.text.trim());
            if (!Math.isFinite(speed) || speed <= 0) throw 'Scroll speed must be a positive number.';
            var stage = stageInput.text.trim();
            if (stage == '') throw 'Enter a stage name.';
            var path = haxe.io.Path.directory(templatePath) + '/' + songId + (difficulty == 'normal' ? '' : '-' + difficulty) + '.json';
            if (FileSystem.exists(path)) throw 'That chart file already exists.';
            var song:Song.SwagSong = cast Json.parse(Json.stringify(template));
            song.stage = stage; song.speed = speed; song.events = [];
            for (section in song.notes) section.sectionNotes = [];
            if (song.notes.length == 0) song.notes.push({sectionNotes: [], sectionBeats: 4, mustHitSection: true,
                gfSection: false, altAnim: false, changeBPM: false, bpm: song.bpm, typeOfSection: 0});
            File.saveContent(path, Json.stringify({song: EditorCompat.legacyCopy(song)}, null, '\t'));
            difficulties.push(difficulty); difficulties.sort(Reflect.compare);
            CoolUtil.difficulties = difficulties.copy();
            PlayState.storyDifficulty = difficulties.indexOf(difficulty);
            PsychUIInputText.focusOn = null;
            ChartSongSelectState.openChart(song, path);
        } catch (e:Dynamic) { status.color = 0xFFFFAAA0; status.text = Std.string(e); }
    }

    override function update(elapsed:Float) {
        if (FlxG.keys.justPressed.ESCAPE) { close(); return; }
        super.update(elapsed);
    }

    override function destroy() {
        PsychUIInputText.focusOn = null;
        EditorCompat.toggleVolumeKeys(true);
        super.destroy();
    }
}
