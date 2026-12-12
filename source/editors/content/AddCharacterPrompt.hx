package editors.content;

import editors.content.Prompt.BasePrompt;
import editors.content.CharacterSheetImporter.CharacterSheet;
import editors.ui.*;
import editors.compat.EditorCompat;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxGradient;
import lime.ui.FileDialog;
import haxe.io.Path;
import sys.FileSystem;
using StringTools;

class AddCharacterPrompt extends BasePrompt implements PsychUIEventHandler.PsychUIEvent
{
    var nameInput:PsychUIInputText;
    var status:FlxText;
    var saveButton:PsychUIButton;
    var plusButton:PsychUIButton;
    var rows:FlxSpriteGroup;
    var scrollHint:FlxText;
    var sheets:Array<CharacterSheet> = [];
    var firstRow = 0;
    var rebuildPending = false;
    var dialog:FileDialog;
    var onCreated:String->Void;
    var disposed = false;
    var browsing = false;

    public function new(onCreated:String->Void) {
        super(760, 570, 'Creating New Character');
        this.onCreated = onCreated;
    }

    function text(x:Float, y:Float, value:String, size:Int):FlxText {
        var label = new FlxText(bg.x + x, bg.y + y, 736 - x, value, size);
        label.font = Paths.font('vcr.ttf');
        label.cameras = cameras;
        add(label);
        return label;
    }

    function style(button:PsychUIButton, color:FlxColor, textColor:FlxColor = FlxColor.WHITE) {
        button.normalStyle = {bgColor: color, textColor: textColor, bgAlpha: 1};
        button.cameras = cameras;
    }

    override function create() {
        super.create();
        var shade = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xBB000000);
        insert(0, shade);
        var gradient = FlxGradient.createGradientFlxSprite(760, 570, [0xFF38004F, 0xFF100019]);
        gradient.setPosition(bg.x, bg.y);
        var bgIndex = members.indexOf(bg);
        remove(bg, true);
        bg.destroy();
        bg = gradient;
        insert(bgIndex, bg);
        insert(members.indexOf(titleText), new FlxSprite(bg.x, bg.y).makeGraphic(760, 30, 0xFF403D44));
        titleText.setPosition(bg.x + 24, bg.y + 5);
        titleText.fieldWidth = 712;
        titleText.font = Paths.font('vcr.ttf');
        titleText.alignment = LEFT;
        text(24, 45, 'Character Info', 28);
        text(24, 90, 'Character Name', 16);
        nameInput = new PsychUIInputText(bg.x + 24, bg.y + 118, 318, 'character', 18);
        add(nameInput);
        text(370, 90, 'Image Attachments', 16);
        text(370, 118, 'Add PNG sprite sheets with matching XML files.', 14);
        var root = Paths.mods(Paths.currentModDirectory != null && Paths.currentModDirectory.length > 0 ? Paths.currentModDirectory : '');
        text(24, 156, 'Folder: ' + root + '/characters/', 14);
        status = text(24, 180, 'Enter a character name and add at least one image.', 14);
        text(24, 220, 'Character Image Files', 16);
        add(new FlxSprite(bg.x + 24, bg.y + 250).makeGraphic(712, 250, 0xFF100019));
        rows = new FlxSpriteGroup();
        add(rows);
        scrollHint = text(32, 484, '', 10);
        scrollHint.color = 0xFFAAAAAA;
        plusButton = new PsychUIButton(bg.x + 164, bg.y + 260, '+', function() {
            sheets.push({png:null, xml:null});
            firstRow = Std.int(Math.max(0, sheets.length - 4));
            rebuildPending = true;
        }, 432, 32);
        style(plusButton, 0xFF003900, 0xFF00FF22);
        add(plusButton);
        var cancel = new PsychUIButton(bg.x + 465, bg.y + 525, 'Cancel', close, 125, 32);
        style(cancel, 0xFF400010);
        add(cancel);
        saveButton = new PsychUIButton(bg.x + 610, bg.y + 525, 'Save & Close', save, 125, 32);
        style(saveButton, 0xFF353039);
        add(saveButton);
        for(member in members) if(member != null) member.cameras = cameras;
        refreshRows();
    }

    function refreshRows() {
        for(row in rows.members.copy()) if(row != null) { rows.remove(row, true); row.destroy(); }
        firstRow = Std.int(Math.max(0, Math.min(firstRow, sheets.length - 4)));
        var end = Std.int(Math.min(sheets.length, firstRow + 4));
        for(i in firstRow...end) {
            var sheet = sheets[i];
            var y = bg.y + 260 + (i - firstRow) * 48;
            var label = sheet.png == null ? 'Upload image...' : Path.withoutDirectory(sheet.png);
            if(sheet.png != null && sheet.xml == null) label += ' (add XML)';
            if(label.length > 53) label = label.substr(0, 50) + '...';
            var upload = new PsychUIButton(bg.x + 32, y, label, function() browse(sheet), 648, 32);
            style(upload, 0xFF353039);
            rows.add(upload);
            var remove = new PsychUIButton(bg.x + 696, y, 'X', function() {
                sheets.remove(sheet);
                rebuildPending = true;
            }, 32, 32);
            style(remove, 0xFF400010);
            rows.add(remove);
        }
        plusButton.y = bg.y + 260 + (end - firstRow) * 48;
        scrollHint.text = sheets.length > 4 ? 'Images ' + (firstRow + 1) + '-' + end + ' of ' + sheets.length + ' - scroll to view more' : '';
        checkRequired();
    }

    function browse(sheet:CharacterSheet) {
        if(browsing) return;
        browsing = true;
        dialog = new FileDialog();
        dialog.onCancel.add(function() browsing = false);
        dialog.onSelect.add(function(path:String) {
            browsing = false;
            if(disposed || !sheets.contains(sheet)) return;
            var extension = Path.extension(path).toLowerCase();
            if(extension == 'png') {
                sheet.png = path;
                var paired = Path.withoutExtension(path) + '.xml';
                sheet.xml = FileSystem.exists(paired) ? paired : null;
            } else if(extension == 'xml') {
                sheet.xml = path;
                if(sheet.png == null) {
                    var paired = Path.withoutExtension(path) + '.png';
                    if(FileSystem.exists(paired)) sheet.png = paired;
                }
            } else { status.text = 'Choose a PNG sprite sheet or Sparrow XML atlas.'; return; }
            status.text = sheet.xml == null ? 'Matching XML not found. Click the row again to select its Sparrow XML.' : '';
            rebuildPending = true;
        });
        if(!dialog.browse(OPEN, 'png,xml', null, 'Upload Character Image / Atlas')) {
            browsing = false;
            status.text = 'The native file picker is unavailable on this platform.';
        }
    }

    function checkRequired() {
        var ready = CharacterAttachment.validName(nameInput.text.trim()) && sheets.length > 0;
        for(sheet in sheets) if(sheet.png == null || sheet.xml == null) ready = false;
        saveButton.active = ready && !browsing;
        saveButton.alpha = saveButton.active ? 1 : 0.5;
    }

    function save() {
        checkRequired();
        if(!saveButton.active) return;
        var name = nameInput.text.trim();
        var root = Paths.mods(Paths.currentModDirectory != null && Paths.currentModDirectory.length > 0 ? Paths.currentModDirectory : '');
        try {
            CharacterSheetImporter.create(name, sheets, root);
        } catch(e:Dynamic) {
            status.text = 'Could not create character: ' + Std.string(e);
            return;
        }
        close();
        onCreated(name);
    }

    public function UIEvent(id:String, sender:Dynamic):Void {
        if(sender == nameInput && saveButton != null) checkRequired();
    }

    override function update(elapsed:Float) {
        EditorCompat.toggleVolumeKeys(PsychUIInputText.focusOn == null);
        if(rebuildPending) { rebuildPending = false; refreshRows(); }
        if(!browsing && sheets.length > 4 && FlxG.mouse.x >= bg.x + 24 && FlxG.mouse.x <= bg.x + 736
            && FlxG.mouse.y >= bg.y + 250 && FlxG.mouse.y <= bg.y + 500 && FlxG.mouse.wheel != 0) {
            firstRow -= FlxG.mouse.wheel;
            refreshRows();
        }
        checkRequired();
        super.update(elapsed);
    }

    override function destroy() {
        disposed = true;
        if(dialog != null) { dialog.onSelect.removeAll(); dialog.onCancel.removeAll(); }
        EditorCompat.toggleVolumeKeys(true);
        super.destroy();
    }
}
