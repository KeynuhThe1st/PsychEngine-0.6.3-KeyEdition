package;

import flixel.FlxG;
import flixel.util.FlxColor;

using StringTools;

/** Codename-inspired events adapted to Psych's two value fields. */
@:access(PlayState)
class KeyEditionEvents
{
	public static final descriptions:Array<Array<String>> = [
		['HScript Call', 'Value 1: Function name.\nValue 2: Comma-separated string arguments (or a JSON array for typed arguments).'],
		['Camera Movement', 'Value 1: Dad / BF / GF (0 / 1 / 2), or auto to resume section following.\nValue 2: false to snap; blank uses normal camera movement.'],
		['Camera Position', 'Value 1: X. Value 2: Y.\nLeave both blank to resume section following.'],
		['Camera Bop', 'Value 1: Bop strength (default 1).\nAdds 0.015 game zoom and 0.03 HUD zoom times the strength.'],
		['Camera Zoom', 'Value 1: Target zoom (default 1).\nValue 2: camera, duration in steps (e.g. camGame,4 or camHUD,0).'],
		['Camera Modulo Change', 'Value 1: Interval (default 4).\nValue 2: strength,type,offset (default 1,BEAT,0).\nTypes: BEAT, STEP, MEASURE. Interval 0 disables bops.'],
		['Camera Flash', 'Value 1: Color (default #FFFFFF).\nValue 2: duration in steps,camera,reversed (default 4,camHUD,false).'],
		['BPM Change', 'Value 1: Target BPM (> 0).\nValue 2: unused.'],
		['Continuous BPM Change', 'Value 1: Target BPM (> 0).\nValue 2: Duration in steps (default 4). BPM changes linearly over steps.'],
		['Time Signature Change', 'Value 1: Numerator (beats per measure).\nValue 2: Denominator (4 = quarter note, 8 = eighth note).'],
		['Scroll Speed Change', 'Value 1: Absolute chart scroll speed (> 0).\nValue 2: Duration in steps (default 0). Respects the constant scroll-speed setting.'],
		['Alt Animation Toggle', 'Value 1: Dad / BF / GF (0 / 1 / 2).\nValue 2: sing,idle booleans (default true,true; false disables both).']
	];

	public var hudZoom:Float = 1;
	public var modulo:Float = -1;
	var strength:Float = 1;
	var unit:String = 'BEAT';
	var offset:Float = 0;
	var lastBop:Float = Math.NaN;
	var transitions:Map<String, {start:Float, target:Float, elapsed:Float, duration:Float}> = [];

	public function new() {}
	public static function number(value:String, fallback:Float):Float {
		var n = Std.parseFloat(value == null ? '' : value);
		return Math.isFinite(n) ? n : fallback;
	}
	static function enabled(value:String, fallback:Bool = true):Bool {
		return value == null || value.trim() == '' ? fallback : ['false', '0', 'off'].indexOf(value.trim().toLowerCase()) == -1;
	}
	static function part(values:Array<String>, index:Int, fallback:String):String {
		return index < values.length && values[index].trim() != '' ? values[index].trim() : fallback;
	}
	function transition(key:String, start:Float, target:Float, steps:Float) {
		transitions.set(key, {start:start, target:target, elapsed:0, duration:Math.max(0, steps) * Conductor.stepCrochet / 1000});
	}
	public function update(p:PlayState, elapsed:Float) {
		for (key in transitions.keys()) {
			var t = transitions.get(key);
			t.elapsed += elapsed * p.playbackRate;
			var ratio = t.duration <= 0 ? 1 : Math.min(1, t.elapsed / t.duration);
			var value = t.start + (t.target - t.start) * ratio;
			switch(key) {
				case 'camGame': p.defaultCamZoom = value; p.camGame.zoom = value;
				case 'camHUD': hudZoom = value; p.camHUD.zoom = value;
				case 'speed': p.songSpeed = value;
			}
			if (ratio >= 1) transitions.remove(key);
		}
	}
	public function step(p:PlayState) {
		if (modulo <= 0) return;
		var time = Conductor.songPosition - ClientPrefs.noteOffset;
		var position = switch(unit) {
			case 'STEP': Conductor.getStep(time);
			case 'MEASURE': Conductor.getMeasure(time);
			default: Conductor.getBeat(time);
		};
		var bucket = Math.floor((position - offset + 0.00001) / modulo);
		if (bucket != lastBop) { lastBop = bucket; bop(p, strength); }
	}
	function bop(p:PlayState, amount:Float) {
		if (!ClientPrefs.camZooms) return;
		p.camZooming = true;
		p.camGame.zoom += 0.015 * amount;
		p.camHUD.zoom += 0.03 * amount;
	}
	public function trigger(p:PlayState, name:String, v1:String, v2:String):Bool {
		v1 = v1 == null ? '' : v1.trim();
		v2 = v2 == null ? '' : v2.trim();
		var args = v2.split(',');
		switch(name) {
			case 'HScript Call':
				var params:Array<Dynamic> = v2 == '' ? [] : cast args;
				if (v2.startsWith('[')) {
					try { var parsed:Dynamic = haxe.Json.parse(v2); if (Std.isOfType(parsed, Array)) params = cast parsed; }
					catch (_:Dynamic) { trace('Invalid HScript Call arguments: ' + v2); return true; }
				}
				#if (hscript && sys)
				if (v1 != '') for (script in p.haxeArray) script.call(v1, params);
				#end
			case 'Camera Movement':
				p.isCameraOnForcedPos = v1.toLowerCase() != 'auto' && v1 != '';
				if (!p.isCameraOnForcedPos) { p.moveCameraSection(); return true; }
				var character = target(p, v1);
				if (character == p.gf && p.gf != null) p.camFollow.set(p.gf.getMidpoint().x + p.gf.cameraPosition[0] + p.girlfriendCameraOffset[0], p.gf.getMidpoint().y + p.gf.cameraPosition[1] + p.girlfriendCameraOffset[1]);
				else p.moveCamera(character == p.dad);
				if (!enabled(v2)) p.camFollowPos.setPosition(p.camFollow.x, p.camFollow.y);
			case 'Camera Position':
				p.isCameraOnForcedPos = v1 != '' || v2 != '';
				if (p.isCameraOnForcedPos) p.camFollow.set(number(v1, p.camFollow.x), number(v2, p.camFollow.y));
				else p.moveCameraSection();
			case 'Camera Bop': bop(p, number(v1, 1));
			case 'Camera Zoom':
				var camera = part(args, 0, 'camGame').toLowerCase() == 'camhud' ? 'camHUD' : 'camGame';
				transition(camera, camera == 'camHUD' ? hudZoom : p.defaultCamZoom, Math.max(0.01, number(v1, 1)), number(part(args, 1, '4'), 4));
				update(p, 0);
			case 'Camera Modulo Change':
				modulo = Math.max(0, number(v1, 4));
				strength = number(part(args, 0, '1'), 1);
				unit = part(args, 1, 'BEAT').toUpperCase();
				offset = number(part(args, 2, '0'), 0);
				lastBop = Math.NaN;
			case 'Camera Flash':
				if (!ClientPrefs.flashing) return true;
				var color = FlxColor.fromString(v1 == '' ? '#FFFFFF' : v1);
				var camera = part(args, 1, 'camHUD').toLowerCase() == 'camgame' ? p.camGame : p.camHUD;
				var duration = Math.max(0.001, number(part(args, 0, '4'), 4) * Conductor.stepCrochet / 1000 / p.playbackRate);
				if (enabled(part(args, 2, 'false'))) camera.fade(color == null ? FlxColor.WHITE : color, duration, false, function() { @:privateAccess camera._fxFadeAlpha = 0; }, true);
				else camera.flash(color == null ? FlxColor.WHITE : color, duration, null, true);
			case 'Scroll Speed Change':
				if (p.songSpeedType != 'constant') {
					if (p.songSpeedTween != null) { p.songSpeedTween.cancel(); p.songSpeedTween = null; }
					transition('speed', p.songSpeed, Math.max(0.01, number(v1, 1)) * ClientPrefs.getGameplaySetting('scrollspeed', 1), number(v2, 0));
					update(p, 0);
				}
			case 'Alt Animation Toggle':
				var character = target(p, v1);
				if (character != null) {
					character.singSuffix = enabled(part(args, 0, 'true')) ? '-alt' : '';
					character.idleSuffix = enabled(part(args, 1, part(args, 0, 'true'))) ? '-alt' : '';
					character.recalculateDanceIdle();
				}
			case 'BPM Change', 'Continuous BPM Change', 'Time Signature Change': // Pre-mapped by Conductor, including seeks.
			default: return false;
		}
		return true;
	}
	static function target(p:PlayState, value:String):Character {
		return switch(value.toLowerCase()) { case 'bf', 'boyfriend', '1': p.boyfriend; case 'gf', 'girlfriend', '2': p.gf; default: p.dad; };
	}
}
