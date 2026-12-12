from pathlib import Path
import shutil
import subprocess
import tempfile

with tempfile.TemporaryDirectory(prefix="keyedition-events-") as temp:
    root = Path(temp)
    shutil.copy("source/backend/KeyEditionEvents.hx", root)
    sources = {
        "flixel/FlxG.hx": "package flixel; class FlxG {}",
        "flixel/util/FlxColor.hx": "package flixel.util; class FlxColor { public static var WHITE:Int = -1; public static function fromString(s:String):Null<Int> return -1; }",
        "ClientPrefs.hx": "class ClientPrefs { public static var camZooms = true; public static var flashing = true; public static var noteOffset = 0.; public static function getGameplaySetting(s:String, d:Float):Float return d; }",
        "Conductor.hx": "class Conductor { public static var stepCrochet = 125.; public static var songPosition = 0.; public static function getStep(t:Float):Float return t/125; public static function getBeat(t:Float):Float return t/500; public static function getMeasure(t:Float):Float return t/2000; }",
        "Point.hx": "class Point { public var x=0.; public var y=0.; public function new() {} public function set(x:Float,y:Float) {this.x=x;this.y=y;} public function setPosition(x:Float,y:Float) set(x,y); }",
        "Camera.hx": "class Camera { public var zoom=1.; public var flashes=0; public var fades=0; public var _fxFadeAlpha=0.; public function new() {} public function flash(c:Int,t:Float,f:Dynamic,b:Bool) flashes++; public function fade(c:Int,t:Float,r:Bool,f:Dynamic,b:Bool) fades++; }",
        "Character.hx": "class Character { public var singSuffix=''; public var idleSuffix=''; public var cameraPosition=[0.,0.]; public function new() {} public function getMidpoint() return new Point(); public function recalculateDanceIdle() {} }",
        "PlayState.hx": r'''class PlayState {
            public var playbackRate=1.; public var defaultCamZoom=1.; public var songSpeed=1.;
            public var camGame=new Camera(); public var camHUD=new Camera();
            public var camZooming=false; public var isCameraOnForcedPos=false;
            public var camFollow=new Point(); public var camFollowPos=new Point();
            public var girlfriendCameraOffset=[0.,0.]; public var gf=new Character();
            public var dad=new Character(); public var boyfriend=new Character();
            public var songSpeedType='multiplicative'; public var songSpeedTween:Dynamic=null;
            public var automatic=false; public function new() {}
            public function moveCameraSection() automatic=true;
            public function moveCamera(dad:Bool) camFollow.set(dad ? 100 : 200,50);
        }''',
        "Check.hx": r'''class Check {
            static function check(ok:Bool, label:String) {if (!ok) throw label;}
            static function main() {
                var p=new PlayState(); var e=new KeyEditionEvents();
                e.trigger(p,'Camera Movement','BF','false');
                check(p.isCameraOnForcedPos && p.camFollowPos.x==200,'camera target and snap');
                e.trigger(p,'Camera Movement','auto','');
                check(!p.isCameraOnForcedPos && p.automatic,'restore section camera');
                e.trigger(p,'Camera Position','25','50');
                check(p.camFollow.x==25 && p.camFollow.y==50,'camera position');
                e.trigger(p,'Alt Animation Toggle','Dad','true,false');
                check(p.dad.singSuffix=='-alt' && p.dad.idleSuffix=='','independent alternate animations');
                e.trigger(p,'Alt Animation Toggle','Dad','false');
                check(p.dad.singSuffix=='','disable alternate animations');
                e.trigger(p,'Camera Zoom','2','camHUD,4'); e.update(p,0.25);
                check(e.hudZoom==1.5,'zoom midpoint'); e.update(p,0.25);
                check(e.hudZoom==2 && p.camHUD.zoom==2,'persistent HUD zoom');
                e.trigger(p,'Scroll Speed Change','3','4'); e.update(p,0.5);
                check(p.songSpeed==3,'scroll speed transition');
                p.songSpeedType='constant'; e.trigger(p,'Scroll Speed Change','8','0');
                check(p.songSpeed==3,'constant speed preference');
                ClientPrefs.flashing=false; e.trigger(p,'Camera Flash','','');
                check(p.camHUD.flashes==0,'flashing preference');
                ClientPrefs.flashing=true; e.trigger(p,'Camera Flash','','4,camHUD,true');
                check(p.camHUD.fades==1,'reverse flash');
                e.trigger(p,'Camera Modulo Change','4','1,BEAT,0');
                e.step(p); var zoom=p.camGame.zoom; Conductor.songPosition=125; e.step(p);
                check(p.camGame.zoom==zoom,'one bop per interval');
                Conductor.songPosition=2000; e.step(p);
                check(p.camGame.zoom>zoom,'next interval bop');
                check(!e.trigger(p,'Play Animation','idle','Dad'),'existing events stay in Psych handler');
                Sys.println('PASS: camera control, zoom, bops, flashes, scroll speed and alternate animations');
            }
        }''',
    }
    for name, source in sources.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(source)
    subprocess.run(["haxe", "-cp", str(root), "--run", "Check"], check=True)
