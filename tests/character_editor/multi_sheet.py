from pathlib import Path
import os, shutil, subprocess, tempfile

with tempfile.TemporaryDirectory(prefix="character-sheets-") as temp:
    root = Path(temp)
    module = root / "editors/content"
    module.mkdir(parents=True)
    for name in ("CharacterAttachment", "CharacterSheetImporter"):
        shutil.copy(f"source/editors/content/{name}.hx", module)
    character = Path("source/objects/Character.hx").read_text()
    typedefs = character[character.index("typedef CharacterFile"):character.index("class Character extends")]
    (root / "Character.hx").write_text(typedefs + "class Character {}")
    (root / "Check.hx").write_text(r'''
import editors.content.CharacterSheetImporter;
import openfl.display.BitmapData;
import openfl.display.PNGEncoderOptions;
import sys.io.File;
import sys.FileSystem;
class Check {
    static function check(ok:Bool, message:String) { if(!ok) throw message; }
    static function fails(fn:Void->Void) {
        var failed = false;
        try fn() catch(e:Dynamic) failed = true;
        check(failed, 'Expected rejection');
    }
    static function main() {
        var root = Sys.args()[0];
        var sheets:Array<CharacterSheet> = [];
        for(i in 0...2) {
            var bitmap = new BitmapData(3, 2, true, i == 0 ? 0xFFFF0000 : 0xFF00FF00);
            var png = root + '/sheet' + i + '.png';
            var xml = root + '/sheet' + i + '.xml';
            File.saveBytes(png, bitmap.encode(bitmap.rect, new PNGEncoderOptions()));
            bitmap.dispose();
            File.saveContent(xml, '<TextureAtlas><SubTexture name="' + (i == 0 ? 'Hero idle0000' : 'Hero left0000')
                + '" x="1" y="0" width="2" height="2" frameX="-1" frameY="-2" frameWidth="4" frameHeight="5"/></TextureAtlas>');
            sheets.push({png:png, xml:xml});
        }
        var mod = root + '/mod';
        CharacterSheetImporter.create('hero', sheets, mod);
        var image = BitmapData.fromFile(mod + '/images/characters/hero.png');
        check(image.width == 3 && image.height == 4, 'Combined dimensions');
        check(image.getPixel32(1, 0) == 0xFFFF0000 && image.getPixel32(1, 2) == 0xFF00FF00, 'Sheet pixels preserved');
        image.dispose();
        var atlas = Xml.parse(File.getContent(mod + '/images/characters/hero.xml')).firstElement();
        var frames = [for(frame in atlas.elements()) frame];
        check(frames[0].get('y') == '0' && frames[1].get('y') == '2', 'Frame offsets match image packing');
        check(frames[1].get('frameX') == '-1' && frames[1].get('frameHeight') == '5', 'Trim metadata retained');
        var json = File.getContent(mod + '/characters/hero.json');
        var data:Dynamic = haxe.Json.parse(json);
        var names = [for(anim in (data.animations:Array<Dynamic>)) anim.anim];
        check(names.indexOf('idle') >= 0 && names.indexOf('singLEFT') >= 0, 'Animations from both sheets');
        fails(function() CharacterSheetImporter.create('hero', sheets, mod));
        check(File.getContent(mod + '/characters/hero.json') == json, 'Existing character protected');
        CharacterSheetImporter.create('single', [sheets[0]], mod);
        check(File.getBytes(mod + '/images/characters/single.png').compare(File.getBytes(sheets[0].png)) == 0, 'Single sheet unchanged');
        fails(function() CharacterSheetImporter.create('duplicate', [sheets[0], sheets[0]], mod));
        fails(function() CharacterSheetImporter.create('empty', [], mod));
        fails(function() CharacterSheetImporter.create('missing', [{png:sheets[0].png, xml:null}], mod));
        File.saveContent(sheets[1].xml, '<TextureAtlas><SubTexture name="bad0000" x="9" y="0" width="2" height="2"/></TextureAtlas>');
        fails(function() CharacterSheetImporter.create('bad', sheets, mod));
        for(name in ['duplicate', 'empty', 'missing', 'bad']) {
            check(!FileSystem.exists(mod + '/characters/' + name + '.json'), 'Failed import leaves no JSON');
            check(!FileSystem.exists(mod + '/images/characters/' + name + '.png'), 'Failed import leaves no PNG');
        }
        Sys.println('PASS: real PNG merge, pixels, atlas offsets, metadata, animations, single-sheet import and failure protection');
    }
}
''')
    subprocess.run(['haxe', '-cp', str(root), '-lib', 'openfl', '-lib', 'lime', '-D', 'lime-cffi', '-D', 'lime-native', '-main', 'Check', '-neko', str(root / 'check.n')], check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    # Lime locates the installed native library through haxelib; also expose it for Neko.
    env = os.environ.copy()
    native = Path('.haxelib/lime/8,0,0/ndll/Windows64').resolve()
    env['PATH'] = str(native) + os.pathsep + env.get('PATH', '')
    shutil.copy(native / 'lime.ndll', root)
    subprocess.run(['neko', str(root / 'check.n'), str(root)], check=True, env=env)
