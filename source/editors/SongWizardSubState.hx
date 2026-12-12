package editors;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.FlxBasic;
import flixel.util.FlxGradient;
import editors.ui.*;
import editors.compat.EditorCompat;
import editors.content.VSlice;
import editors.content.Codename;
import editors.content.Kade;
import Song.SwagSong;
import sys.FileSystem;
import sys.io.File;
import haxe.Json;
using StringTools;

/** Creates a standalone song in the active mod without altering week lists. */
class SongWizardSubState extends MusicBeatSubstate {
    var panel:FlxTypedGroup<FlxBasic>;
    var status:FlxText;
    var next:PsychUIButton;
    var nameInput:PsychUIInputText;
    var bpmInput:PsychUIInputText;
    var beatsInput:PsychUIInputText;
    var denominatorInput:PsychUIInputText;
    var diffInput:PsychUIInputText;
    var songName = '';
    var bpm = '100';
    var beats = '4';
    var denominator = '4';
    var diffName = 'normal';
    var inst = '';
    var vocals = '';
    var importing = false;
    var format = 0;
    var step = 0;
    var busy = false;
    var dialog:lime.ui.FileDialog;
    var charts:Map<String, SwagSong> = [];
    var chartData:Dynamic;
    var metadata:Dynamic;
    var importedDifficulty = 'normal';
    var rebuildPending = false;
    var renameInput:PsychUIInputText;
    var left:Float;
    var top:Float;

    public function new() { super(); }

    override function create() {
        super.create();
        EditorCompat.toggleVolumeKeys(false);
        add(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xBB000000));
        left = (FlxG.width - 760) / 2; top = (FlxG.height - 380) / 2;
        var bg = FlxGradient.createGradientFlxSprite(760, 380, [0xFF38004F, 0xFF100019]);
        bg.setPosition(left, top); add(bg);
        panel = new FlxTypedGroup<FlxBasic>(); add(panel);
        renderNow();
    }

    function text(x:Float, y:Float, value:String, size:Int = 16):FlxText {
        var t = new FlxText(left + x, top + y, 710 - x, value, size);
        t.font = Paths.font('vcr.ttf'); panel.add(t); return t;
    }
    function button(x:Float, y:Float, value:String, callback:Void->Void, width:Int = 150):PsychUIButton {
        var b = new PsychUIButton(left + x, top + y, value, callback, width, 32);
        b.normalStyle = {bgColor: 0xFF353039, textColor: 0xFFFFFFFF, bgAlpha: 1};
        b.text.font = Paths.font('vcr.ttf'); b.text.size = 16;
        panel.add(b); return b;
    }
    function input(x:Float, y:Float, width:Int, value:String):PsychUIInputText {
        var field = new PsychUIInputText(left + x, top + y, width, value, 18);
        panel.add(field); return field;
    }
    function remember() {
        if (nameInput != null) {
            songName = nameInput.text.trim(); bpm = bpmInput.text;
            beats = beatsInput.text; denominator = denominatorInput.text;
        }
        if (renameInput != null) songName = renameInput.text.trim();
        if (diffInput != null) diffName = diffInput.text.trim().toLowerCase();
    }
    function render() { rebuildPending = true; }
    function renderNow() {
        rebuildPending = false;
        PsychUIInputText.focusOn = null;
        for (item in panel.members) item.destroy(); panel.clear();
        renameInput = null;
        nameInput = null; bpmInput = null; beatsInput = null; denominatorInput = null; diffInput = null;
        panel.add(new FlxSprite(left, top).makeGraphic(760, 30, 0xFF403D44));
        text(20, 5, (importing ? 'Importing Song' : 'Creating New Song') + ' (' + (step + 1) + '/' + (importing ? 3 : 2) + ')');
        status = text(20, 273, '', 16); status.color = 0xFFFFAAA0;
        button(450, 332, 'Close', function() { if (!busy) close(); }, 125);
        next = button(595, 332, 'Next >', advance, 140);
        if (step > 0) button(290, 332, '< Back', function() { remember(); step--; render(); }, 140);
        if (!importing && step == 0) {
            text(20, 45, 'Song Info', 28);
            text(20, 94, 'Song Name'); nameInput = input(20, 119, 320, songName);
            text(365, 94, 'BPM'); bpmInput = input(365, 119, 70, bpm);
            text(460, 94, 'Time Signature');
            beatsInput = input(460, 119, 50, beats); text(515, 119, '/');
            denominatorInput = input(545, 119, 50, denominator);
            audioFields(170);
            button(20, 332, 'Import from...', function() { remember(); importing = true; step = 0; render(); });
        } else if (importing && step == 0) {
            text(20, 48, 'Import Source:', 28); text(20, 96, 'Chart Format');
            button(20, 176, 'Choose chart...', chooseChart, 210);
            if (format == 0 || format == 1) button(250, 176, 'Choose metadata...', chooseMetadata, 230);
            text(20, 222, charts.keys().hasNext() ? 'Chart loaded: ' + songName : chartData != null ? 'Chart loaded. Choose its metadata JSON.' : 'Choose a chart file to continue.');
            button(20, 332, '< New song', function() { importing = false; step = 0; render(); });
            var dropdown = new PsychUIDropDownMenu(left + 20, top + 123,
                ['Codename Engine', 'V-Slice', 'V-Slice Project (.fnfc)', 'Kade Engine', 'Psych/0.7/1.0 Engine'], function(i, _) {
                    if (i == format) return;
                    format = i; charts = []; chartData = null; metadata = null; render();
                }, 450);
            dropdown.selectedIndex = format; panel.add(dropdown);
        } else if (importing && step == 1) {
            text(20, 48, 'Add Audios', 28); audioFields(110);
        } else {
            text(20, 48, importing ? 'Import Song' : 'Chart Setup', 28);
            text(20, 85, 'Song Name'); renameInput = input(20, 110, 330, songName);
            if (!importing) { text(20, 154, 'Difficulty'); diffInput = input(20, 181, 300, diffName); }
            else text(20, 160, 'Difficulties: ' + [for (key in charts.keys()) key].join(', '));
            text(20, 218, 'Save to: ' + destination() + 'data/' + Paths.formatToSongPath(songName));
            if (importing && (format == 0 || format == 3 || format == 4)) text(20, 243, 'Custom events, note types, scripts and assets may need porting.', 14);
            next.label = importing ? 'Import' : 'Create';
        }
    }

    function audioFields(y:Float) {
        text(20, y, 'Inst Audio File * Required *'); text(390, y, 'Vocal Audio File');
        button(20, y + 30, inst == '' ? 'Choose Inst.ogg...' : haxe.io.Path.withoutDirectory(inst), function() { pick('ogg', function(path) { inst = path; remember(); render(); }); }, 330);
        button(390, y + 30, vocals == '' ? 'Choose Voices.ogg...' : haxe.io.Path.withoutDirectory(vocals), function() { pick('ogg', function(path) { vocals = path; remember(); render(); }); }, 330);
        if (vocals != '') button(390, y + 69, 'Clear vocals', function() { vocals = ''; remember(); render(); }, 160);
    }

    function pick(filter:String, callback:String->Void) {
        if (busy) return;
        busy = true; PsychUIInputText.focusOn = null;
        dialog = new lime.ui.FileDialog();
        dialog.onCancel.add(function() busy = false);
        dialog.onSelect.add(function(path) {
            busy = false;
            try { callback(path); } catch (e:Dynamic) { status.text = 'Could not read file: ' + Std.string(e); }
        });
        dialog.browse(lime.ui.FileDialogType.OPEN, filter);
    }

    function chooseChart() {
        pick(format == 2 ? 'fnfc' : 'json', function(path) {
            charts = []; chartData = null; metadata = null;
            if (format == 0) {
                var base = haxe.io.Path.withoutExtension(haxe.io.Path.withoutDirectory(path));
                importedDifficulty = base;
                chartData = Json.parse(File.getContent(path));
                if (chartData == null || !Std.isOfType(chartData.strumLines, Array)) {
                    chartData = null;
                    throw 'Choose a Codename chart JSON containing strumLines.';
                }
                if (chartData.meta != null) convertCodename();
            } else if (format == 3) {
                var base = haxe.io.Path.withoutExtension(haxe.io.Path.withoutDirectory(path));
                var fallback = base;
                for (suffix in ['-easy', '-normal', '-hard']) if (fallback.endsWith(suffix)) fallback = fallback.substr(0, fallback.length - suffix.length);
                var metaPath = haxe.io.Path.directory(path) + '/_meta.json';
                var meta:Dynamic = FileSystem.exists(metaPath) ? Json.parse(File.getContent(metaPath)) : null;
                var song:SwagSong = cast Kade.parse(File.getContent(path), fallback, meta);
                validate(song);
                EditorCompat.convert(song);
                var id = Paths.formatToSongPath(song.song);
                var diff = base.startsWith(id + '-') ? base.substr(id.length + 1) : base.startsWith(fallback + '-') ? base.substr(fallback.length + 1) : 'normal';
                charts.set(diff.toLowerCase(), song); songName = song.song;
            } else if (format == 4) {
                var song = EditorCompat.parseJSON(File.getContent(path), path, null);
                validate(song);
                EditorCompat.convert(song);
                var base = haxe.io.Path.withoutExtension(haxe.io.Path.withoutDirectory(path)).toLowerCase();
                var id = Paths.formatToSongPath(song.song);
                var diff = base.startsWith(id + '-') ? base.substr(id.length + 1) : 'normal';
                charts.set(diff, song); songName = song.song;
            } else if (format == 1) chartData = Json.parse(File.getContent(path));
            else {
                var entries = haxe.zip.Reader.readZip(new haxe.io.BytesInput(File.getBytes(path)));
                for (entry in entries) {
                    if (!entry.fileName.endsWith('.json')) continue;
                    var data:Dynamic = Json.parse(haxe.zip.Reader.unzip(entry).toString());
                    if (data.notes != null && data.scrollSpeed != null) chartData = data;
                    if (data.songName != null && data.playData != null) metadata = data;
                }
                convertVSlice();
            }
            render();
        });
    }
    function chooseMetadata() {
        pick('json', function(path) {
            charts = [];
            metadata = Json.parse(File.getContent(path));
            if (chartData != null) {
                if (format == 0) convertCodename(); else convertVSlice();
            }
            render();
        });
    }
    function convertCodename() {
        var song:SwagSong = cast Codename.convert(chartData, metadata);
        validate(song);
        EditorCompat.convert(song);
        var id = Paths.formatToSongPath(song.song);
        var diff = importedDifficulty;
        if (diff == id) diff = 'normal';
        else if (diff.startsWith(id + '-')) diff = diff.substr(id.length + 1);
        charts = [];
        charts.set(diff.toLowerCase(), song);
        songName = song.song;
    }
    function convertVSlice() {
        if (chartData == null || metadata == null || metadata.timeChanges == null || metadata.timeChanges.length == 0)
            throw 'A V-Slice chart and matching metadata are required.';
        var pack = VSlice.convertToPsych(chartData, Json.parse(Json.stringify(metadata)));
        for (key => song in pack.difficulties) {
            validate(song);
            EditorCompat.convert(song);
            if (pack.events != null) song.events = pack.events.events;
        }
        charts = pack.difficulties; songName = metadata.songName;
    }
    static function validate(song:SwagSong) {
        if (song == null || song.song == null || song.song.trim() == '' || song.notes == null || !Math.isFinite(song.bpm) || song.bpm <= 0)
            throw 'This is not a valid song chart.';
    }
    function ready():Bool {
        if (busy || rebuildPending) return false;
        if (importing && step == 0) return charts.keys().hasNext();
        if ((!importing && step == 0) || (importing && step == 1)) {
            if (inst == '' || !FileSystem.exists(inst)) return false;
            if (!importing) {
                var b = Std.parseFloat(bpmInput.text);
                var n = Std.parseFloat(beatsInput.text);
                var d = Std.parseFloat(denominatorInput.text);
                return nameInput.text.trim() != '' && Math.isFinite(b) && b > 0 && b <= 999
                    && n >= 1 && n <= 32 && n == Math.floor(n) && [1., 2., 4., 8., 16.].contains(d);
            }
        }
        return true;
    }
    function advance() {
        if (!ready()) return;
        remember();
        if (step < (importing ? 2 : 1)) { step++; render(); return; }
        try { save(); } catch (e:Dynamic) { status.text = Std.string(e); }
    }
    function destination():String {
        return Paths.currentModDirectory == null || Paths.currentModDirectory == '' ? 'mods/' : 'mods/' + Paths.currentModDirectory + '/';
    }
    static function safeID(value:String):String {
        var id = Paths.formatToSongPath(value);
        if (id == '' || !~/^[a-z0-9][a-z0-9_-]*$/.match(id)) throw 'Use letters, numbers, spaces, hyphens or underscores in song/difficulty names.';
        return id;
    }
    function save() {
        var id = safeID(songName);
        if (!importing) {
            var diff = safeID(diffName);
            var sectionBeats = Std.parseFloat(beats) * 4 / Std.parseFloat(denominator);
            var song:SwagSong = {song: songName, bpm: Std.parseFloat(bpm), speed: 1, needsVoices: vocals != '',
                player1: 'bf', player2: 'dad', gfVersion: 'gf', stage: 'stage', events: [], format: 'psych_v1',
                notes: [{sectionNotes: [], sectionBeats: sectionBeats,
                    mustHitSection: true, gfSection: false, altAnim: false, changeBPM: false, bpm: Std.parseFloat(bpm), typeOfSection: 0}]};
            Reflect.setField(song, 'timeSignature', [Std.parseInt(beats), Std.parseInt(denominator)]);
            charts = []; charts.set(diff, song);
        }
        var root = destination();
        var dataFolder = root + 'data/' + id;
        var audioFolder = root + 'songs/' + id;
        if (FileSystem.exists(dataFolder) || FileSystem.exists(audioFolder)) throw 'A song with this folder name already exists. Choose another name.';
        var output:Map<String, String> = [];
        for (diff => song in charts) {
            safeID(diff); validate(song); song.song = songName; song.needsVoices = vocals != '';
            output.set(id + (diff == 'normal' ? '' : '-' + diff) + '.json', Json.stringify({song: EditorCompat.legacyCopy(song)}, null, '\t'));
        }
        if (!output.keys().hasNext()) throw 'No difficulties were found in this chart.';
        var instBytes = File.getBytes(inst);
        if (instBytes.length < 4 || instBytes.getString(0, 4) != 'OggS') throw 'Instrumental must be an OGG audio file.';
        var vocalBytes = vocals == '' ? null : File.getBytes(vocals);
        if (vocalBytes != null && (vocalBytes.length < 4 || vocalBytes.getString(0, 4) != 'OggS')) throw 'Vocals must be an OGG audio file.';
        var written:Array<String> = [];
        try {
            FileSystem.createDirectory(dataFolder); FileSystem.createDirectory(audioFolder);
            for (file => contents in output) { written.push(dataFolder + '/' + file); File.saveContent(dataFolder + '/' + file, contents); }
            written.push(audioFolder + '/Inst.ogg'); File.saveBytes(audioFolder + '/Inst.ogg', instBytes);
            if (vocalBytes != null) { written.push(audioFolder + '/Voices.ogg'); File.saveBytes(audioFolder + '/Voices.ogg', vocalBytes); }
        } catch (e:Dynamic) {
            for (path in written) if (FileSystem.exists(path)) FileSystem.deleteFile(path);
            for (path in [dataFolder, audioFolder]) if (FileSystem.exists(path)) FileSystem.deleteDirectory(path);
            throw 'Could not save song: ' + Std.string(e);
        }
        var diffs = [for (diff in charts.keys()) diff]; diffs.sort(Reflect.compare);
        var selected = diffs.indexOf('normal'); if (selected < 0) selected = 0;
        CoolUtil.difficulties = diffs; PlayState.storyDifficulty = selected;
        var diff = diffs[selected];
        ChartSongSelectState.openChart(charts.get(diff), dataFolder + '/' + id + (diff == 'normal' ? '' : '-' + diff) + '.json');
    }

    override function update(elapsed:Float) {
        next.active = ready(); next.alpha = next.active ? 1 : 0.4;
        if (!busy && FlxG.keys.justPressed.ESCAPE) { close(); return; }
        super.update(elapsed);
        if (rebuildPending) renderNow();
    }
    override function destroy() {
        PsychUIInputText.focusOn = null;
        EditorCompat.toggleVolumeKeys(true);
        super.destroy();
    }
}
