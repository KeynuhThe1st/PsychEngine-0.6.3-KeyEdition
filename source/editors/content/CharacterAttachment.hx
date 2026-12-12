package editors.content;

import Character.CharacterFile;
import Character.AnimArray;
import sys.FileSystem;
import sys.io.File;
using StringTools;

class CharacterAttachment
{
    public static function validName(name:String):Bool
        return ~/^[A-Za-z0-9][A-Za-z0-9_-]*$/.match(name) && !~/^(con|prn|aux|nul|com[1-9]|lpt[1-9])$/i.match(name);

    public static function animations(xml:String):Array<AnimArray>
    {
        var root = Xml.parse(xml).firstElement();
        if(root == null || root.nodeName != 'TextureAtlas') throw 'Expected a Sparrow TextureAtlas XML file.';
        var prefixes:Array<String> = [];
        for(frame in root.elementsNamed('SubTexture')) {
            var name = frame.get('name');
            if(name == null || name.length == 0) throw 'Atlas contains an unnamed frame.';
            var prefix = ~/[0-9]+$/.replace(name, '');
            if(prefix.length == 0) prefix = name;
            if(!prefixes.contains(prefix)) prefixes.push(prefix);
        }
        if(prefixes.length == 0) throw 'The atlas contains no animation frames.';
        prefixes.sort(function(a, b) return a.length - b.length);
        var result:Array<AnimArray> = [];
        var used:Array<String> = [];
        for(prefix in prefixes) {
            var lower = prefix.toLowerCase();
            var name = prefix.trim();
            for(direction in ['LEFT', 'DOWN', 'UP', 'RIGHT'])
                if(lower.contains(direction.toLowerCase())) name = 'sing' + direction + (lower.contains('miss') ? 'miss' : '');
            if(lower.contains('idle')) name = 'idle';
            if(lower.contains('danceleft')) name = 'danceLeft';
            if(lower.contains('danceright')) name = 'danceRight';
            var base = name;
            var suffix = 2;
            while(used.contains(name)) name = base + '_' + suffix++;
            used.push(name);
            result.push({anim:name, name:prefix, fps:24, loop:false, indices:[], offsets:[0, 0]});
        }
        if(!used.contains('idle') && !used.contains('danceLeft')) result[0].anim = 'idle';
        return result;
    }

    public static function create(name:String, png:String, xml:String, root:String):Void
    {
        if(!validName(name)) throw 'Use letters, numbers, hyphens or underscores for the Character Name.';
        if(png == null || xml == null) throw 'Attach a PNG sprite sheet and its Sparrow XML atlas.';
        var imageBytes = File.getBytes(png);
        if(imageBytes.length < 24 || imageBytes.get(0) != 137 || imageBytes.getString(1, 3) != 'PNG') throw 'The image is not a valid PNG.';
        var xmlText = File.getContent(xml);
        createFromData(name, imageBytes, xmlText, root);
    }

    public static function createFromData(name:String, imageBytes:haxe.io.Bytes, xmlText:String, root:String):Void
    {
        if(!validName(name)) throw 'Use letters, numbers, hyphens or underscores for the Character Name.';
        var anims = animations(xmlText);
        var jsonPath = root + '/characters/' + name + '.json';
        var imagePath = root + '/images/characters/' + name;
        var targets = [jsonPath, imagePath + '.png', imagePath + '.xml'];
        for(path in targets) if(FileSystem.exists(path)) throw 'Character or attachment already exists: ' + name + '. Choose another name.';
        var data:CharacterFile = {
            animations:anims, image:'characters/' + name, scale:1, sing_duration:4,
            healthicon:'face', position:[0, 0], camera_position:[0, 0], flip_x:false,
            no_antialiasing:false, healthbar_colors:[161, 161, 161]
        };
        FileSystem.createDirectory(root + '/characters');
        FileSystem.createDirectory(root + '/images/characters');
        var written:Array<String> = [];
        try {
            written.push(targets[1]); File.saveBytes(targets[1], imageBytes);
            written.push(targets[2]); File.saveContent(targets[2], xmlText);
            written.push(targets[0]); File.saveContent(targets[0], haxe.Json.stringify(data, null, '\t'));
        } catch(e:Dynamic) {
            for(path in written) if(FileSystem.exists(path)) FileSystem.deleteFile(path);
            throw e;
        }
    }
}
