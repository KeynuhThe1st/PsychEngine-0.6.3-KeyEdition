from pathlib import Path
import shutil, subprocess, tempfile, json, xml.etree.ElementTree as ET

with tempfile.TemporaryDirectory(prefix="key-stage-") as temp:
    root = Path(temp)
    def write(name, text):
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
    shutil.copy("source/backend/StageData.hx", root)
    write("editors/content/LegacyStageTemplates.hx", Path("source/editors/content/LegacyStageTemplates.hx").read_text())
    write("editors/content/StageHistory.hx", Path("source/editors/content/StageHistory.hx").read_text())
    write("Song.hx", "typedef SwagSong = Dynamic; class Song {}")
    write("ClientPrefs.hx", "class ClientPrefs { public static var lowQuality=false; public static var globalAntialiasing=true; }")
    write("PlayState.hx", "class PlayState { public static var isStoryMode=false; }")
    write("Character.hx", "typedef AnimArray = Dynamic; class Character {}")
    write("openfl/utils/Assets.hx", "package openfl.utils; class Assets { public static function exists(p:String) return false; public static function getText(p:String) return ''; }")
    write("flixel/FlxG.hx", "package flixel; class FlxG { public static var log = new Log(); } class Log { public function new() {} public function error(s:String) {} }")
    # Use the actual installed color parser: a permissive mock hid the original regression.
    flixel = Path('.haxelib/flixel/5,2,2/flixel')
    write('flixel/util/FlxColor.hx', (flixel/'util/FlxColor.hx').read_text())
    write('flixel/system/macros/FlxMacroUtil.hx', (flixel/'system/macros/FlxMacroUtil.hx').read_text())
    write('flixel/math/FlxMath.hx', 'package flixel.math; class FlxMath { public static function wrap(v:Int,a:Int,b:Int):Int return v; public static function bound(v:Float,a:Float,b:Float):Float return Math.max(a,Math.min(b,v)); public static function roundDecimal(v:Float,n:Int):Float return v; }')
    write("flixel/FlxSprite.hx", '''package flixel;
class Point { public var x:Float=1; public var y:Float=1; public function new() {} public function set(x:Float=0,y:Float=0) {this.x=x;this.y=y;} }
class Anim { public var curAnim:Dynamic; public function new() {} public function addByPrefix(a:String,n:String,f:Int,l:Bool) {} public function addByIndices(a:String,n:String,i:Array<Int>,s:String,f:Int,l:Bool) {} }
class FlxSprite {
 public var ID:Int; public var x:Float; public var y:Float; public var frames:Dynamic;
 public var scale=new Point(); public var scrollFactor=new Point(); public var offset=new Point(); public var animation=new Anim();
 public var color:Int; public var alpha:Float=1; public var angle:Float=0; public var antialiasing:Bool=true; public var flipX:Bool=false; public var flipY:Bool=false;
 public function new(x:Float=0,y:Float=0) {this.x=x;this.y=y;}
 public function makeGraphic(w:Int,h:Int,c:Int) {} public function loadGraphic(g:Dynamic) {}
 public function updateHitbox() {offset.set(-99,-99);}
}''')
    write("StageSprite.hx", '''class StageSprite extends flixel.FlxSprite {
 public var offsets:Map<String,Array<Float>>=[];
 public function addOffset(n:String,x:Float,y:Float) offsets.set(n,[x,y]);
 public function playAnim(n:String,force:Bool) {animation.curAnim={name:n}; if(offsets.exists(n)) {var o=offsets[n];offset.set(o[0],o[1]);}}
 public static function getAtlas(s:String):Dynamic return s;
}''')
    write("Paths.hx", '''class Paths {
 public static var currentLevel:String;
 public static var loaded:Array<String>=[];
 public static function getPreloadPath(p:String) return p;
 public static function modFolders(p:String) return 'missing/'+p;
 public static function image(p:String):Dynamic {loaded.push('image:'+p);return p;}
 public static function sound(p:String):Dynamic {loaded.push('sound:'+p);return p;}
 public static function music(p:String):Dynamic {loaded.push('music:'+p);return p;}
 public static function returnSound(p:String,k:String):Dynamic {loaded.push(p+':'+k);return k;}
}''')
    write("Check.hx", '''import StageData; import editors.content.StageHistory;
class Group { public var members:Array<flixel.FlxSprite>=[];public function new() {} public function add(s:flixel.FlxSprite) members.push(s); }
class Check {
 static function check(ok:Bool,msg:String) { if(!ok) throw msg; }
 static function main() {
  var history=new StageHistory();history.push('a');history.push('a');check(history.undo()==null,'duplicate checkpoint');
  history.push('b');history.push('c');check(history.undo()=='b','undo');check(history.redo()=='c','redo');
  history.undo();history.push('branch');check(history.redo()==null,'new branch');
  history=new StageHistory();for(i in 0...120) history.push(''+i);for(i in 0...99) check(history.undo()==''+(118-i),'bounded undo');check(history.undo()==null,'bound');
  for(low in [false,true]) for(story in [false,true]) {
   ClientPrefs.lowQuality=low;PlayState.isStoryMode=story;
   check(StageData.validateVisibility(3),'both qualities');check(StageData.validateVisibility(null),'legacy missing filter');
   check(StageData.validateVisibility(1)==low,'low quality');check(StageData.validateVisibility(2)==!low,'high quality');
   check(StageData.validateVisibility(7)==story,'story filter');check(StageData.validateVisibility(11)==!story,'freeplay filter');
  }
  ClientPrefs.lowQuality=false;PlayState.isStoryMode=false;
  var gf=new flixel.FlxSprite(), dad=new flixel.FlxSprite(), bf=new flixel.FlxSprite(), group=new Group();
  var objects:Array<Dynamic>=[{type:'square',name:'back',x:-100,y:50,scale:[200,300],scroll:[0.5,0.7],color:'FF0000',alpha:0.4,angle:15,filters:3},
   {type:'gfGroup'}, {type:'dad'}, {type:'animatedSprite',name:'front',image:'test',x:10,y:20,scale:[2,2],scroll:[1,1],color:'FFFFFF',filters:3,firstAnimation:'idle',animations:[{anim:'idle',name:'idle',fps:24,loop:true,indices:[],offsets:[7,8]}]}, {type:'boyfriend'}, {type:'gf'},
   {type:'square',name:'dad',x:0,y:0,filters:3}];
  var map=StageData.addObjectsToState(objects,gf,dad,bf,group);
  check(group.members.length==5,'no duplicate characters/reserved name collision');
  check(group.members[1]==gf && group.members[2]==dad && group.members[4]==bf,'character layering');
  var back=map['back'];check(back.x==-100 && back.scale.y==300 && back.scrollFactor.x==0.5 && back.alpha==0.4,'transform round trip');
  check(map['front'].offset.x==7 && map['front'].offset.y==8,'animation offsets survive hitbox update');
  check(back.color==0xFFFF0000 && map['front'].color==0xFFFFFFFF,'bare JSON hex colors render correctly');
  for(color in ['FFFFFF','#FFFFFF','0xFFFFFF',' FFFFFF ']) check(StageData.colorFromString(color)==0xFFFFFFFF,'white color forms');
  check(StageData.colorFromString('bad-color')==0xFFFFFFFF,'invalid color fallback');
  var data=StageData.dummy();data.preload={};Reflect.setField(data.preload,'images/test',3);Reflect.setField(data.preload,'sounds/test',1);
  StageData.preloadAssets(data);check(Paths.loaded.contains('image:test') && !Paths.loaded.contains('sound:test'),'preload filters');
  var round:StageFile=cast haxe.Json.parse(haxe.Json.stringify(data));check(round.isPixelStage==false && round.boyfriend[0]==770,'legacy JSON compatibility');
  for(name in ['stage','spooky','philly','limo','mall','mallEvil','school','schoolEvil','tank']) {
   var template=StageData.dummy();template._editorMeta=null;
   check(editors.content.LegacyStageTemplates.apply(name,template),'built-in template exists');
   check(template.objects.length>3,'scenery is populated');
   var scene=new Group();StageData.addObjectsToState(template.objects,gf,dad,bf,scene,true);
   check(scene.members.length==template.objects.length,'all template layers instantiate');
   Sys.println('TEMPLATE:'+haxe.Json.stringify({name:name,objects:template.objects}));
  }
  Sys.println('PASS: undo/redo, history bounds, quality/story filters, layer order, transforms, animation offsets, preload and JSON compatibility');
 }
}''')
    result = subprocess.run(["haxe", "-cp", str(root), "--run", "Check"], capture_output=True, text=True)
    if result.returncode: raise RuntimeError(result.stdout + result.stderr)
    count = 0
    for line in result.stdout.splitlines():
        if not line.startswith("TEMPLATE:"):
            print(line)
            continue
        scene = json.loads(line[9:])
        for obj in scene["objects"]:
            if "image" not in obj:
                continue
            matches = list(Path("assets").glob("*/images/" + obj["image"] + ".png"))
            assert matches, (scene["name"], obj["image"], "missing image")
            if obj["type"] == "animatedSprite":
                png = matches[0]
                xml, txt = png.with_suffix(".xml"), png.with_suffix(".txt")
                names = [v.attrib["name"] for v in ET.parse(xml).getroot()] if xml.exists() else [v.split(" = ")[0] for v in txt.read_text().splitlines()]
                for anim in obj["animations"]:
                    assert any(n.startswith(anim["name"]) for n in names), (scene["name"], obj["image"], anim["name"], "missing prefix")
        count += 1
    print(f"PASS: {count} built-in scenery templates, image files and atlas animation prefixes")
