package editors;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxGradient;
import editors.ui.*;
import editors.compat.EditorCompat;
import sys.FileSystem;
import sys.io.File;
using StringTools;

class NewStageSubState extends MusicBeatSubstate {
    var nameInput:PsychUIInputText;
    var pathInput:PsychUIInputText;
    var status:FlxText;
    var left:Float;
    var top:Float;

    public function new() { super(); }

    public static function destination():String {
        #if MODS_ALLOWED
        return Paths.mods((Paths.currentModDirectory == null || Paths.currentModDirectory == ''
            ? '' : Paths.currentModDirectory + '/') + 'stages/');
        #else
        return Paths.getPreloadPath('stages/');
        #end
    }

    override function create() {
        super.create();
        cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
        EditorCompat.toggleVolumeKeys(false);
        add(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xBB000000));
        left = (FlxG.width - 760) / 2; top = (FlxG.height - 270) / 2;
        var bg = FlxGradient.createGradientFlxSprite(760, 270, [0xFF38004F, 0xFF100019]);
        bg.setPosition(left, top); add(bg);
        add(new FlxSprite(left, top).makeGraphic(760, 30, 0xFF403D44));
        text(24, 5, 'Creating New Stage', 16);
        text(24, 45, 'Stage Info', 28);
        text(24, 90, 'Stage Name', 16);
        text(370, 90, 'Stage Path (filename, without .json)', 16);
        nameInput = new PsychUIInputText(left + 24, top + 118, 318, '', 18); add(nameInput);
        pathInput = new PsychUIInputText(left + 370, top + 118, 318, '', 18); add(pathInput);
        text(24, 156, 'Folder: ' + destination(), 14);
        status = text(24, 180, 'Leave Stage Path empty to use the stage name.', 14);
        var cancel = new PsychUIButton(left + 465, top + 225, 'Cancel', close, 125, 32);
        cancel.normalStyle = {bgColor: 0xFF400010, textColor: 0xFFFFFFFF, bgAlpha: 1}; add(cancel);
        var save = new PsychUIButton(left + 610, top + 225, 'Save & Close', createStage, 125, 32);
        save.normalStyle = {bgColor: 0xFF353039, textColor: 0xFFFFFFFF, bgAlpha: 1}; add(save);
        // State cameras affect drawing, but controls also need the HUD camera
        // explicitly for mouse hit tests when the stage camera is zoomed/panned.
        for (member in members) member.cameras = cameras;
    }

    function text(x:Float, y:Float, value:String, size:Int):FlxText {
        var label = new FlxText(left + x, top + y, 736 - x, value, size);
        label.font = Paths.font('vcr.ttf'); add(label); return label;
    }

    function createStage() {
        var name = nameInput.text.trim();
        var id = pathInput.text.trim();
        if (id == '') id = Paths.formatToSongPath(name);
        if (name == '') { status.text = 'Enter a stage name.'; return; }
        if (!~/^[a-zA-Z0-9_-]+$/.match(id) || ~/^(con|prn|aux|nul|com[0-9]|lpt[0-9])$/i.match(id)) {
            status.text = 'Use letters, numbers, hyphens or underscores for Stage Path.'; return;
        }
        try {
            var path = destination() + id + '.json';
            for (existing in StageSelectState.discover()) if (existing.toLowerCase() == id.toLowerCase())
                throw 'That stage already exists. Choose another Stage Path.';
            for (extension in ['json', 'lua', 'hx']) {
                if (FileSystem.exists(destination() + id + '.' + extension)
                    || Paths.fileExists('stages/' + id + '.' + extension, TEXT))
                    throw 'That stage path is already in use.';
            }
            var data = StageData.dummy();
            data.objects = [{type: 'gf'}, {type: 'dad'}, {type: 'boyfriend'}];
            Reflect.setField(data._editorMeta, 'name', name);
            FileSystem.createDirectory(destination());
            File.saveContent(path, haxe.Json.stringify(data, null, '\t'));
            PsychUIInputText.focusOn = null;
            LoadingState.loadAndSwitchState(new StageEditorState(id, data), false);
        } catch (e:Dynamic) { status.text = 'Could not create stage: ' + Std.string(e); }
    }

    override function update(elapsed:Float) {
        super.update(elapsed);
        if (FlxG.keys.justPressed.ESCAPE) close();
    }

    override function destroy() {
        PsychUIInputText.focusOn = null;
        EditorCompat.toggleVolumeKeys(true);
        super.destroy();
    }
}
