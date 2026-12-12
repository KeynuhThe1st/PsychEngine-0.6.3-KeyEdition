package editors.content;

import openfl.display.BitmapData;
import openfl.display.PNGEncoderOptions;
import openfl.geom.Point;
import sys.io.File;

typedef CharacterSheet = {
    var png:String;
    var xml:String;
}

class CharacterSheetImporter
{
    public static function create(name:String, sheets:Array<CharacterSheet>, root:String):Void
    {
        if(sheets.length == 0) throw 'Add at least one character image.';
        var bitmaps:Array<BitmapData> = [];
        var combined:BitmapData = null;
        try {
            var atlas = Xml.createElement('TextureAtlas');
            atlas.set('imagePath', name + '.png');
            var frameNames:Map<String, Bool> = [];
            var width = 0;
            var height = 0;
            for(sheet in sheets) {
                if(sheet.png == null || sheet.xml == null) throw 'Every image needs a PNG and matching Sparrow XML.';
                var bitmap = BitmapData.fromFile(sheet.png);
                if(bitmap == null) throw 'Could not decode ' + sheet.png;
                bitmaps.push(bitmap);
                var xml = File.getContent(sheet.xml);
                CharacterAttachment.animations(xml);
                for(frame in Xml.parse(xml).firstElement().elementsNamed('SubTexture')) {
                    var frameName = frame.get('name');
                    if(frameNames.exists(frameName)) throw 'Duplicate frame "' + frameName + '". Use sheets with distinct frame names.';
                    frameNames.set(frameName, true);
                    var x = Std.parseInt(frame.get('x'));
                    var y = Std.parseInt(frame.get('y'));
                    var w = Std.parseInt(frame.get('width'));
                    var h = Std.parseInt(frame.get('height'));
                    if(x == null || y == null || w == null || h == null || x < 0 || y < 0 || w <= 0 || h <= 0
                        || x + w > bitmap.width || y + h > bitmap.height)
                        throw 'Invalid frame bounds in ' + sheet.xml + ': ' + frameName;
                    var copy = Xml.parse(frame.toString()).firstElement();
                    copy.set('y', Std.string(y + height));
                    atlas.addChild(copy);
                }
                width = Std.int(Math.max(width, bitmap.width));
                height += bitmap.height;
                if(width > 8192 || height > 8192) throw 'Combined image exceeds 8192 pixels. Use smaller sprite sheets.';
            }
            if(sheets.length == 1) {
                CharacterAttachment.create(name, sheets[0].png, sheets[0].xml, root);
            } else {
                combined = new BitmapData(width, height, true, 0);
                var y = 0;
                for(bitmap in bitmaps) {
                    combined.copyPixels(bitmap, bitmap.rect, new Point(0, y));
                    y += bitmap.height;
                }
                CharacterAttachment.createFromData(name, combined.encode(combined.rect, new PNGEncoderOptions()), atlas.toString(), root);
            }
        } catch(e:Dynamic) {
            for(bitmap in bitmaps) bitmap.dispose();
            if(combined != null) combined.dispose();
            throw e;
        }
        for(bitmap in bitmaps) bitmap.dispose();
        if(combined != null) combined.dispose();
    }
}
