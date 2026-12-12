from pathlib import Path
import subprocess, tempfile, shutil

with tempfile.TemporaryDirectory(prefix="character-import-") as temp:
    root = Path(temp)
    module = root / "editors/content"
    module.mkdir(parents=True)
    shutil.copy("source/editors/content/CharacterAttachment.hx", module)
    character = Path("source/objects/Character.hx").read_text()
    typedefs = character[character.index("typedef CharacterFile"):character.index("class Character extends")]
    (root / "Character.hx").write_text(typedefs + "class Character {}")
    (root / "Check.hx").write_text(r'''import editors.content.CharacterAttachment;
import sys.io.File;
import sys.FileSystem;
class Check {
    static function check(value:Bool, message:String) { if(!value) throw message; }
    static function fails(fn:Void->Void) { var rejected = false; try fn() catch(e:Dynamic) rejected = true; check(rejected, "Expected rejection"); }
    static function main() {
        var root = Sys.args()[0];
        var png = root + "/sheet.png";
        var xml = root + "/sheet.xml";
        File.saveBytes(png, haxe.crypto.Base64.decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aGDcAAAAASUVORK5CYII="));
        File.saveContent(xml, '<TextureAtlas><SubTexture name="Hero idle0000"/><SubTexture name="Hero idle0001"/><SubTexture name="Hero left0000"/><SubTexture name="Hero left miss0000"/></TextureAtlas>');
        CharacterAttachment.create("hero", png, xml, root + "/mod");
        var json = root + "/mod/characters/hero.json";
        var before = File.getContent(json);
        var data:Dynamic = haxe.Json.parse(before);
        check(data.image == "characters/hero", "Psych image path");
        check(data.animations.length == 3, "Frame prefixes grouped");
        var names:Array<String> = [for(a in (data.animations:Array<Dynamic>)) a.anim];
        check(names.contains("idle") && names.contains("singLEFT") && names.contains("singLEFTmiss"), "Animation names mapped");
        check(File.getBytes(root + "/mod/images/characters/hero.png").compare(File.getBytes(png)) == 0, "Image bytes preserved");
        fails(function() CharacterAttachment.create("hero", png, xml, root + "/mod"));
        check(File.getContent(json) == before, "Existing character unchanged");
        for(name in ["../escape", "a/b", "CON", "", "a.b"]) check(!CharacterAttachment.validName(name), "Invalid name rejected: " + name);
        fails(function() CharacterAttachment.animations('<character/>'));
        fails(function() CharacterAttachment.animations('<TextureAtlas/>'));
        File.saveContent(xml, '<invalid/>');
        fails(function() CharacterAttachment.create("bad", png, xml, root + "/mod"));
        check(!FileSystem.exists(root + "/mod/characters/bad.json"), "Invalid attachment leaves no character");
        check(!FileSystem.exists(root + "/mod/images/characters/bad.png"), "Invalid attachment leaves no image");
        Sys.println("PASS: import, animation detection, image copy, duplicate protection, names and malformed attachments");
    }
}
''')
    subprocess.run(["haxe", "-cp", str(root), "--run", "Check", str(root)], check=True)
