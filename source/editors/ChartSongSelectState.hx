package editors;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.group.FlxGroup.FlxTypedGroup;
import editors.compat.EditorCompat;
import sys.FileSystem;
import sys.io.File;
import haxe.Json;
using StringTools;

typedef EditorSongEntry = {
    var id:String;
    var title:String;
    var icon:String;
    var charts:Map<String, String>;
}

class ChartSongSelectState extends MusicBeatState {
    var songs:Array<EditorSongEntry> = [];
    var rows:FlxTypedGroup<Alphabet>;
    var icons:FlxTypedGroup<HealthIcon>;
    var selected:Int = 0;
    var songIndex:Int = -1;
    var difficulties:Array<String> = [];
    var error:FlxText;

    override function create() {
        super.create();
        FlxG.mouse.visible = true;
        FlxG.camera.bgColor = 0xFF000000;
        var bg = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
        bg.scrollFactor.set();
        bg.color = 0xFF353535;
        add(bg);
        rows = new FlxTypedGroup<Alphabet>(); add(rows);
        icons = new FlxTypedGroup<HealthIcon>(); add(icons);
        error = label(12, FlxG.height - 50, '', 16);
        Paths.setCurrentLevel('shared');
        discover(); rebuild();
    }

    function label(x:Float, y:Float, value:String, size:Int):FlxText {
        var text = new FlxText(x, y, FlxG.width - 24, value, size);
        text.font = Paths.font('vcr.ttf'); add(text); return text;
    }

    function discover() {
        var found:Map<String, EditorSongEntry> = [];
        var roots = HaxeScriptPaths.folders(['data']);
        roots.push('assets/shared/data/');
        for (root in roots) {
            if (!FileSystem.exists(root) || !FileSystem.isDirectory(root)) continue;
            for (id in FileSystem.readDirectory(root)) {
                var folder = root + id + '/';
                if (!FileSystem.isDirectory(folder)) continue;
                for (file in FileSystem.readDirectory(folder)) {
                    if (!file.endsWith('.json') || file == 'events.json') continue;
                    var base = file.substr(0, file.length - 5);
                    if (base != id && !base.startsWith(id + '-')) continue;
                    try {
                        var chart:Dynamic = Json.parse(File.getContent(folder + file));
                        if (chart.song != null && !Std.isOfType(chart.song, String)) chart = chart.song;
                        if (!Std.isOfType(chart.song, String) || !Std.isOfType(chart.notes, Array) || chart.bpm == null) continue;
                        var entry = found.get(id);
                        if (entry == null) {
                            var icon:String = chart.player2 == null ? 'face' : chart.player2;
                            try {
                                var character:Dynamic = Json.parse(Paths.getTextFromFile('characters/' + icon + '.json'));
                                if (character.healthicon != null) icon = character.healthicon;
                            } catch (_:Dynamic) {}
                            entry = {id: id, title: chart.song, icon: icon, charts: []};
                            found.set(id, entry);
                        }
                        var diff = base == id ? 'normal' : base.substr(id.length + 1);
                        if (!entry.charts.exists(diff)) entry.charts.set(diff, folder + file);
                    } catch (e:Dynamic) { trace('Skipping chart $folder$file: $e'); }
                }
            }
        }
        songs = [for (entry in found) entry];
        songs.sort(function(a, b) return Reflect.compare(a.title.toLowerCase(), b.title.toLowerCase()));
    }

    function rebuild() {
        error.text = '';
        for (row in rows.members) row.destroy(); rows.clear();
        for (icon in icons.members) icon.destroy(); icons.clear();
        var names = ['ADD SONG'];
        if (songIndex < 0) {
            for (song in songs) names.push(song.title);
        } else {
            difficulties = [for (diff in songs[songIndex].charts.keys()) diff];
            difficulties.sort(Reflect.compare);
            names = [for (diff in difficulties) diff];
            names.push('NEW DIFFICULTY');
        }
        for (i in 0...names.length) {
            var row = new Alphabet(90, 320, names[i], true);
            row.isMenuItem = true;
            row.targetY = i - selected;
            if (row.width > 980) row.scaleX = 980 / row.width;
            row.snapToPosition();
            if (songIndex < 0 && i == 0) row.color = 0xFF29CD35;
            if (songIndex >= 0 && i == difficulties.length) row.color = 0xFF29CD35;
            rows.add(row);
            if (songIndex < 0 && i > 0) {
                var icon = new HealthIcon(songs[i - 1].icon);
                icon.sprTracker = row;
                icon.setPosition(row.x + row.width + 12, row.y - 30);
                icons.add(icon);
            }
        }
        positionRows();
    }

    function positionRows() {
        for (i in 0...rows.length) {
            var row = rows.members[i];
            row.targetY = i - selected;
            row.alpha = i == selected ? 1 : 0.6;
            if (songIndex < 0 && i > 0) {
                var icon = icons.members[i - 1];
                icon.alpha = row.alpha;
            }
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
        if (controls.BACK) {
            if (songIndex >= 0) { selected = songIndex + 1; songIndex = -1; rebuild(); }
            else MusicBeatState.switchState(new MasterEditorMenu());
            return;
        }
        var accept = controls.ACCEPT;
        if (FlxG.mouse.justPressed) for (i in 0...rows.length) {
            var row = rows.members[i];
            if (row.visible && (FlxG.mouse.overlaps(row)
                || (songIndex < 0 && i > 0 && FlxG.mouse.overlaps(icons.members[i - 1])))) {
                selected = i; positionRows(); accept = true; break;
            }
        }
        if (accept) {
            if (songIndex >= 0) {
                if (selected == difficulties.length) {
                    var entry = songs[songIndex];
                    var template = entry.charts.get(entry.charts.exists('normal') ? 'normal' : difficulties[0]);
                    openSubState(new NewDifficultySubState(entry.id, template, difficulties.copy()));
                    return;
                }
                try {
                    var path = songs[songIndex].charts.get(difficulties[selected]);
                    var song = EditorCompat.parseJSON(File.getContent(path));
                    var eventsPath = haxe.io.Path.directory(path) + '/events.json';
                    if (FileSystem.exists(eventsPath)) {
                        var events = EditorCompat.parseJSON(File.getContent(eventsPath));
                        if (events.events != null) for (event in events.events) {
                            var serialized = Json.stringify(event);
                            var duplicate = false;
                            for (existing in song.events) if (Json.stringify(existing) == serialized) { duplicate = true; break; }
                            if (!duplicate) song.events.push(event);
                        }
                    }
                    CoolUtil.difficulties = difficulties.copy(); PlayState.storyDifficulty = selected;
                    openChart(song, path);
                } catch (e:Dynamic) { error.text = 'Could not open chart: ' + Std.string(e); }
            } else if (selected == 0) openSubState(new SongWizardSubState());
            else { songIndex = selected - 1; selected = 0; rebuild(); }
        }
        super.update(elapsed);
    }

    public static function openChart(song:Song.SwagSong, path:String) {
        PlayState.SONG = song;
        PlayState.isStoryMode = false; PlayState.chartingMode = false;
        EditorCompat.lastChart = song; EditorCompat.chartPath = path;
        StageData.loadDirectory(song);
        LoadingState.loadAndSwitchState(new ChartingState(), false);
    }
}
