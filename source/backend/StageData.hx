package;

#if MODS_ALLOWED
import sys.io.File;
import sys.FileSystem;
#else
import openfl.utils.Assets;
#end
import haxe.Json;
import haxe.format.JsonParser;
import Song;

import flixel.FlxSprite;
import flixel.FlxG;
import flixel.util.FlxColor;
using StringTools;

typedef StageFile = {
	@:optional var objects:Array<Dynamic>;
	@:optional var preload:Dynamic;
	@:optional var _editorMeta:Dynamic;
	@:optional var stageUI:String;
	var directory:String;
	var defaultZoom:Float;
	var isPixelStage:Bool;

	var boyfriend:Array<Dynamic>;
	var girlfriend:Array<Dynamic>;
	var opponent:Array<Dynamic>;
	var hide_girlfriend:Bool;

	var camera_boyfriend:Array<Float>;
	var camera_opponent:Array<Float>;
	var camera_girlfriend:Array<Float>;
	var camera_speed:Null<Float>;
}

enum abstract LoadFilters(Int) from Int from UInt to Int to UInt
{
	var LOW_QUALITY:Int = (1 << 0);
	var HIGH_QUALITY:Int = (1 << 1);

	var STORY_MODE:Int = (1 << 2);
	var FREEPLAY:Int = (1 << 3);
}

class StageData {
	public static function dummy():StageFile
	{
		return {
			directory: "",
			defaultZoom: 0.9,
			stageUI: "normal",
			isPixelStage: false,

			boyfriend: [770, 100],
			girlfriend: [400, 130],
			opponent: [100, 100],
			hide_girlfriend: false,

			camera_boyfriend: [0, 0],
			camera_opponent: [0, 0],
			camera_girlfriend: [0, 0],
			camera_speed: 1,

			_editorMeta: {
				gf: "gf",
				dad: "dad",
				boyfriend: "bf"
			}
		};
	}


	public static var forceNextDirectory:String = null;
	public static function loadDirectory(SONG:SwagSong) {
		var stage:String = '';
		if(SONG.stage != null) {
			stage = SONG.stage;
		} else if(SONG.song != null) {
			switch (SONG.song.toLowerCase().replace(' ', '-'))
			{
				case 'spookeez' | 'south' | 'monster':
					stage = 'spooky';
				case 'pico' | 'blammed' | 'philly' | 'philly-nice':
					stage = 'philly';
				case 'milf' | 'satin-panties' | 'high':
					stage = 'limo';
				case 'cocoa' | 'eggnog':
					stage = 'mall';
				case 'winter-horrorland':
					stage = 'mallEvil';
				case 'senpai' | 'roses':
					stage = 'school';
				case 'thorns':
					stage = 'schoolEvil';
				case 'ugh' | 'guns' | 'stress':
					stage = 'tank';
				default:
					stage = 'stage';
			}
		} else {
			stage = 'stage';
		}

		var stageFile:StageFile = getStageFile(stage);
		if(stageFile == null) { //preventing crashes
			forceNextDirectory = '';
		} else {
			forceNextDirectory = stageFile.directory;
		}
	}

    public static function stagePath(stage:String):String {
        #if MODS_ALLOWED
        var mod = Paths.modFolders('stages/' + stage + '.json');
        if(FileSystem.exists(mod)) return mod;
        #end
        return Paths.getPreloadPath('stages/' + stage + '.json');
    }
	public static function getStageFile(stage:String):StageFile {
		var rawJson:String = null;
		var path:String = Paths.getPreloadPath('stages/' + stage + '.json');

		#if MODS_ALLOWED
		var modPath:String = Paths.modFolders('stages/' + stage + '.json');
		if(FileSystem.exists(modPath)) {
			rawJson = File.getContent(modPath);
		} else if(FileSystem.exists(path)) {
			rawJson = File.getContent(path);
		}
		#else
		if(Assets.exists(path)) {
			rawJson = Assets.getText(path);
		}
		#end
		else
		{
			return null;
		}
		var data:StageFile = cast Json.parse(rawJson);
        if(!Reflect.hasField(data, 'isPixelStage')) data.isPixelStage = data.stageUI == 'pixel';
        var defaults:Dynamic = dummy();
        for(field in ['directory','defaultZoom','boyfriend','girlfriend','opponent','hide_girlfriend','camera_boyfriend','camera_opponent','camera_girlfriend','camera_speed'])
            if(Reflect.field(data, field) == null) Reflect.setField(data, field, Reflect.field(defaults, field));
        return data;
	}
    /** Resolve the editor's image/audio preload list through the active mod. */
    public static function preloadAssets(data:StageFile):Void {
        if(data.preload == null) return;
        function load(key:String):Void {
            var dot = key.lastIndexOf('.');
            var bare = dot > key.lastIndexOf('/') ? key.substring(0, dot) : key;
            if(key.startsWith('images/')) Paths.image(bare.substr(7));
            else if(key.startsWith('sounds/')) Paths.sound(bare.substr(7));
            else if(key.startsWith('music/')) Paths.music(bare.substr(6));
            else if(key.startsWith('songs/')) Paths.returnSound('songs', bare.substr(6));
        }
        for(key in Reflect.fields(data.preload)) {
            if(!validateVisibility(Reflect.field(data.preload, key))) continue;
            try {
                #if MODS_ALLOWED
                if(key.endsWith('/')) {
                    var roots = [Paths.modFolders(key), Paths.getPreloadPath(key), 'assets/shared/' + key];
                    if(Paths.currentLevel != null) roots.push('assets/' + Paths.currentLevel + '/' + key);
                    var seen:Map<String,Bool> = [];
                    function walk(folder:String, prefix:String):Void {
                        if(!FileSystem.exists(folder) || !FileSystem.isDirectory(folder)) return;
                        for(file in FileSystem.readDirectory(folder)) {
                            var full = folder + '/' + file;
                            var asset = prefix + file;
                            if(FileSystem.isDirectory(full)) walk(full, asset + '/');
                            else if(!seen.exists(asset) && (file.endsWith('.png') || file.endsWith('.ogg'))) {
                                seen.set(asset, true); load(asset);
                            }
                        }
                    }
                    for(root in roots) walk(root, key);
                } else
                #end
                load(key);
            } catch(e:Dynamic) trace('Stage preload failed: ' + key + ': ' + e);
        }
    }

	public static var reservedNames:Array<String> = ['gf', 'gfGroup', 'dad', 'dadGroup', 'boyfriend', 'boyfriendGroup']; //blocks these names from being used on stage editor's name input text
	public static function addObjectsToState(objectList:Array<Dynamic>, gf:FlxSprite, dad:FlxSprite, boyfriend:FlxSprite, ?group:Dynamic = null, ?ignoreFilters:Bool = false)
	{
		var addedObjects:Map<String, FlxSprite> = [];
		for (num => data in objectList)
		{
			if (data == null) continue;

			switch(data.type)
			{
				case 'gf', 'gfGroup':
					if(gf != null && !addedObjects.exists('gf'))
					{
						gf.ID = num; 
						if (group != null) group.add(gf);
						addedObjects.set('gf', gf);
					}
				case 'dad', 'dadGroup':
					if(dad != null && !addedObjects.exists('dad'))
					{
						dad.ID = num;
						if (group != null) group.add(dad);
						addedObjects.set('dad', dad);
					}
				case 'boyfriend', 'boyfriendGroup':
					if(boyfriend != null && !addedObjects.exists('boyfriend'))
					{
						boyfriend.ID = num;
						if (group != null) group.add(boyfriend);
						addedObjects.set('boyfriend', boyfriend);
					}

				case 'square', 'sprite', 'animatedSprite':
                    if(data.name == null || reservedNames.contains(data.name) || addedObjects.exists(data.name)) continue;
					if(!ignoreFilters && !validateVisibility(data.filters)) continue;

					var spr:StageSprite = new StageSprite(data.x, data.y);
					spr.ID = num;
					if(data.type != 'square')
					{
						if(data.type == 'sprite')
							spr.loadGraphic(Paths.image(data.image));
						else
							spr.frames = StageSprite.getAtlas(data.image);
						
						if(data.type == 'animatedSprite' && data.animations != null)
						{
							var anims:Array<Character.AnimArray> = cast data.animations;
							for (key => anim in anims)
							{
								if(anim.indices == null || anim.indices.length < 1)
									spr.animation.addByPrefix(anim.anim, anim.name, anim.fps, anim.loop);
								else
									spr.animation.addByIndices(anim.anim, anim.name, anim.indices, '', anim.fps, anim.loop);
	
								if(anim.offsets != null)
									spr.addOffset(anim.anim, anim.offsets[0], anim.offsets[1]);
	
								if(spr.animation.curAnim == null || data.firstAnimation == anim.anim)
									spr.playAnim(anim.anim, true);
							}
						}
						for (varName in ['antialiasing', 'flipX', 'flipY'])
						{
							var dat:Dynamic = Reflect.getProperty(data, varName);
							if(dat != null) Reflect.setProperty(spr, varName, dat);
						}
						if(!ClientPrefs.globalAntialiasing) spr.antialiasing = false;
					}
					else
					{
						spr.makeGraphic(1, 1, FlxColor.WHITE);
						spr.antialiasing = false;
					}

					if(data.scale != null && (data.scale[0] != 1.0 || data.scale[1] != 1.0))
					{
						spr.scale.set(data.scale[0], data.scale[1]);
						spr.updateHitbox();
					}
					if(data.scroll != null) spr.scrollFactor.set(data.scroll[0], data.scroll[1]);
					if(data.color != null) spr.color = colorFromString(data.color);
					
					for (varName in ['alpha', 'angle'])
					{
						var dat:Dynamic = Reflect.getProperty(data, varName);
						if(dat != null) Reflect.setProperty(spr, varName, dat);
					}

					// updateHitbox changes offset in Flixel 5; restore the chosen animation offset last.
                    if(data.type == 'animatedSprite' && spr.animation.curAnim != null) spr.playAnim(spr.animation.curAnim.name, true);
                    if (group != null) group.add(spr);
					addedObjects.set(data.name, spr);

				default:
					var err = '[Stage .JSON file] Unknown sprite type detected: ${data.type}';
					trace(err);
					FlxG.log.error(err);
			}
		}
		return addedObjects;
	}

    public static function colorFromString(value:String):FlxColor {
        if(value == null) return FlxColor.WHITE;
        value = value.trim();
        if(~/^[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/.match(value)) value = '#' + value;
        var color = FlxColor.fromString(value);
        return color == null ? FlxColor.WHITE : color;
    }

	public static function validateVisibility(filters:Null<Int>)
	{
		if(filters == null) return true;
		if((filters & STORY_MODE) != 0 && !PlayState.isStoryMode) return false;
		if((filters & FREEPLAY) != 0 && PlayState.isStoryMode) return false;

		return ((ClientPrefs.lowQuality && (filters & LOW_QUALITY) == LOW_QUALITY) ||
			(!ClientPrefs.lowQuality && (filters & HIGH_QUALITY) == HIGH_QUALITY));
	}
}
