package;

#if CRASH_HANDLER
import openfl.Assets;
import flixel.FlxG;
import haxe.CallStack;
import haxe.CallStack.StackItem;
import haxe.Timer;
import openfl.Lib;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.errors.Error;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.events.UncaughtErrorEvent;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextBorderStyle;
import openfl.geom.ColorTransform;
import openfl.ui.Keyboard;
import openfl.geom.Rectangle;


/** Crash overlay adapted from the local Codename Engine CrashHandler. */
#if (cpp && windows)
@:cppFileCode('#include <windows.h>')
#end
class CrashHandler {
 public static var blocking(default, null):Bool = false;
 static var overlay:CrashOverlay;
 static var restarting:Bool = false;
 public static function init():Void {
  Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaughtError);
  #if cpp
  untyped __global__.__hxcpp_set_critical_error_handler(onCriticalError);
  #end
 }
 #if cpp
 static function onCriticalError(message:Dynamic):Void {
  // Returning here makes hxcpp display its native dialog and terminate.
  throw Std.string(message);
 }
 #end
 static function onUncaughtError(e:UncaughtErrorEvent):Void {
  e.preventDefault();
  e.stopImmediatePropagation();
  present(describe(e.error), CallStack.exceptionStack(true));
 }
 public static function present(message:String, stack:Array<StackItem>):Void {
  if (blocking) return;
  blocking = true;
  var report = formatReport(message, stack);
  try {
   if (!sys.FileSystem.exists("crash")) sys.FileSystem.createDirectory("crash");
   var path = "crash/PsychEngine_" + Date.now().toString().split(":").join("-").split(" ").join("_") + ".txt";
   sys.io.File.saveContent(path, report);
   report += "\n\nCrash dump: " + path;
  } catch (error:Dynamic) {
   report += "\n\nCould not save crash dump: " + Std.string(error);
  }
  Sys.println(report);
  try { if (FlxG.sound != null) FlxG.sound.pause(); } catch (_:Dynamic) {}
  try { openfl.media.SoundMixer.stopAll(); } catch (_:Dynamic) {}
  try { openfl.ui.Mouse.show(); } catch (_:Dynamic) {}
  if (Main.fpsVar != null) Main.fpsVar.visible = false;
  overlay = new CrashOverlay(report);
  Lib.current.addChild(overlay);
 }
 public static function quitGame():Void {
  Sys.exit(0);
 }
 public static function restartGame():Void {
  if (restarting) return;
  restarting = true;
  try {
   // A detached fresh process also clears scripts, timers and damaged static state.
   #if (cpp && windows)
   if (!launchWindows(Sys.programPath())) throw "Windows could not launch the engine.";
   #else
   new sys.io.Process(Sys.programPath(), Sys.args());
   #end
  } catch (error:Dynamic) {
   restarting = false;
   if (overlay != null) overlay.showFailure("Restart failed: " + Std.string(error));
   return;
  }
  quitGame();
 }
 #if (cpp && windows)
 @:functionCode('
  STARTUPINFOW startup = {};
  startup.cb = sizeof(startup);
  PROCESS_INFORMATION process = {};
  if (!CreateProcessW(executable.wchar_str(), NULL, NULL, NULL, FALSE, 0, NULL, NULL, &startup, &process)) return false;
  CloseHandle(process.hThread);
  CloseHandle(process.hProcess);
  return true;
 ')
 static function launchWindows(executable:String):Bool { return false; }
 #end
 public static function clearOverlay(screen:CrashOverlay):Void {
  if (overlay == screen) overlay = null;
 }
	static function describe(error:Dynamic):String {
		if (error == null) return "Unknown error";
		if (Std.isOfType(error, Error))
			return (cast error:Error).message;
		if (Std.isOfType(error, ErrorEvent))
			return (cast error:ErrorEvent).text;
		return Std.string(error);
	}

	static function formatReport(message:String, stack:Array<StackItem>):String {
		if (message == null || message.length == 0) message = "Unknown error";
		message = message.split("\r\n").join("\n").split("\r").join("\n");

		var lines = [];
		if (stack != null) for (item in stack) lines.push(formatItem(item));
		var traceText = lines.length == 0 ? "(no stack trace was captured)" : lines.join("\n");
		var report = 'ERROR\n$message\n\nSTACK\n$traceText';
		return report;
	}

	static function formatItem(item:StackItem):String {
		return switch (item) {
			case CFunction:
				"Native function";
			case Module(name):
				'Module $name';
			case FilePos(parent, file, line, col):
				if (parent == null) '$file:$line' else switch (parent) {
					case Method(cls, fn): '$cls.$fn():$line';
					case LocalFunction(v): 'local function $v:$line';
					default: '$file:$line';
				}
			case LocalFunction(v):
				'Local function $v';
			case Method(cls, fn):
				'$cls.$fn()';
		}
	}

}

/**
 * Full-screen crash screen. It animates on its own enter-frame listener so it
 * keeps moving after Flixel updates are paused.
 */
class CrashOverlay extends Sprite {
	static inline var INTRO_TIME:Float = 0.5;

	var pixels:BitmapData;
	var ownsPixels:Bool = false;
	var background:Bitmap;
	var ghostRed:Bitmap;
	var ghostCyan:Bitmap;
	var flash:Shape;
	var scan:Shape;
	var slices:Shape;
	var info:Bitmap;
	var quitButton:CrashButton;
	var resetButton:CrashButton;
	var fullText:String;
	var fieldWidth:Float = -1;
	var fittedHeight:Float = -1;
	var flashW:Float = -1;
	var flashH:Float = -1;
	var elapsed:Float = 0;
	var intro:Float = 0;
	var lastStamp:Float;
	var dismissing:Bool = false;
	var disposed:Bool = false;
	var keyStage:Stage;
    var scrollY:Float = 0;
    var maxScroll:Float = 0;
    var viewHeight:Float = 0;
    var infoScrollRect:Rectangle;
	public function new(report:String) {
		super();
		fullText = report;
		mouseEnabled = true;
		mouseChildren = false;
        infoScrollRect = new Rectangle();
		lastStamp = Timer.stamp();
		build();
		addEventListener(Event.ADDED_TO_STAGE, onAdded);
		addEventListener(Event.ENTER_FRAME, onFrame);
	}

	public function showFailure(message:String) {
		fullText += "\n\n" + message;
		fieldWidth = -1;
	}

	function loadBackground():BitmapData {
		var path = "assets/images/game/codenameerrorbg.png";
		try {
			if (Assets.exists(path)) return Assets.getBitmapData(path);
		} catch (_:Dynamic) {}
		ownsPixels = true;
		return new BitmapData(16, 16, false, 0xFF14001E);
	}

	function build() {
		pixels = loadBackground();

		background = new Bitmap(pixels, null, true);
		ghostCyan = new Bitmap(pixels, null, true);
		ghostRed = new Bitmap(pixels, null, true);
		ghostCyan.blendMode = BlendMode.ADD;
		ghostRed.blendMode = BlendMode.ADD;
		ghostCyan.transform.colorTransform = new ColorTransform(0.35, 0.85, 1, 1, 0, 40, 80);
		ghostRed.transform.colorTransform = new ColorTransform(1, 0.2, 0.45, 1, 60, 0, 20);

		flash = new Shape();
		scan = new Shape();
		slices = new Shape();
		info = new Bitmap(new BitmapData(1, 1, true, 0), null, false);
		info.smoothing = false;

		mouseChildren = true;

		quitButton = new CrashButton("QUIT GAME", 0xFF6E1F1F, 0xFFB33A3A, function() {
			if (dismissing || elapsed < 0.45) return;
			CrashHandler.quitGame();
		});
		resetButton = new CrashButton("RESTART ENGINE", 0xFF1F3A6E, 0xFF3A5FB3, function() {
			if (dismissing || elapsed < 0.45) return;
			CrashHandler.restartGame();
		});

		addChild(background);
		addChild(ghostCyan);
		addChild(ghostRed);
		addChild(flash);
		addChild(scan);
		addChild(slices);
		addChild(info);
		addChild(quitButton);
		addChild(resetButton);
	}

	function onAdded(_) {
		removeEventListener(Event.ADDED_TO_STAGE, onAdded);
		keyStage = stage;
		if (keyStage != null) {
			keyStage.addEventListener(Event.RESIZE, onResize);
			keyStage.addEventListener(KeyboardEvent.KEY_DOWN, onKey, true, 1000);
            keyStage.addEventListener(MouseEvent.MOUSE_WHEEL, onWheel);
		}
		place();
	}

	function onResize(_) place();

	function onKey(e:KeyboardEvent) {
		if (dismissing || elapsed < 0.45) return;
		switch (e.keyCode) {
			case Keyboard.UP: if (maxScroll > 0) scrollY = Math.max(0, scrollY - 40);
			case Keyboard.DOWN: if (maxScroll > 0) scrollY = Math.min(maxScroll, scrollY + 40);
		}
	}

	function onWheel(e:MouseEvent) {
		if (dismissing || elapsed < 0.45 || maxScroll <= 0) return;
		scrollY -= e.delta * 30;
		if (scrollY < 0) scrollY = 0;
		if (scrollY > maxScroll) scrollY = maxScroll;
	}

	public function dismiss() {
		dismissing = true;
	}

	function onFrame(_) {
		var now = Timer.stamp();
		var dt = now - lastStamp;
		lastStamp = now;
		if (dt < 0 || dt > 0.05) dt = 1 / 60;
		elapsed += dt;

		if (dismissing) {
			alpha -= dt / 0.28;
			if (alpha <= 0) dispose();
			return;
		}

		if (intro < 1) intro = Math.min(1, intro + dt / INTRO_TIME);
		place();
	}

	function bake(textW:Float, maxH:Float):BitmapData {
		var message = fullText;
		var size = 22;
		var result:BitmapData = null;
		try {
			while (true) {
				var label = new FlxText(0, 0, Std.int(textW), message, size);
				label.alignment = FlxTextAlign.CENTER;
				label.setFormat(Paths.font("pixel.otf"), size, 0xFFFFFFFF, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, 0xFF000000);
				label.borderSize = 2;
				label.antialiasing = false;
                var textHeight = label.height;
                var tooTall = textHeight > maxH && size > 14;

                if ((!tooTall || size <= 14) && label.graphic != null && label.graphic.bitmap != null)
                    result = label.graphic.bitmap.clone();
                label.destroy();
                if (!tooTall || size <= 14) break;
                size -= 2;
        
			}
		} catch (err:Dynamic) {
			trace('Could not draw crash text: $err');
		}
		if (result == null) {
			// Keep diagnostics readable even if Flixel font rendering caused the crash.
			var fallback = new openfl.text.TextField();
			fallback.defaultTextFormat = new openfl.text.TextFormat("_sans", 16, 0xFFFFFF);
			fallback.width = textW;
			fallback.wordWrap = true;
			fallback.autoSize = openfl.text.TextFieldAutoSize.LEFT;
			fallback.text = message;
			result = new BitmapData(Std.int(textW), Std.int(fallback.height + 4), true, 0);
			result.draw(fallback);
		}
		return result;
	}

	function place() {
		var w = stage != null ? stage.stageWidth : Lib.current != null && Lib.current.stage != null ? Lib.current.stage.stageWidth : 1280;
		var h = stage != null ? stage.stageHeight : Lib.current != null && Lib.current.stage != null ? Lib.current.stage.stageHeight : 720;
		var ease = 1 - Math.pow(1 - intro, 3);
		var breathe = 1 + Math.sin(elapsed * 1.5) * 0.006;
		var glitching = (elapsed % 2.8) > 2.55;
		var zoom = (1 + (1 - ease) * 0.07) * breathe;
		var bw = pixels.width <= 0 ? 1 : pixels.width;
		var bh = pixels.height <= 0 ? 1 : pixels.height;
		var scaleX = (w / bw) * zoom;
		var scaleY = (h / bh) * zoom;
		var glitchX = glitching ? (Math.random() * 16 - 8) : 0;

		background.scaleX = ghostRed.scaleX = ghostCyan.scaleX = scaleX;
		background.scaleY = ghostRed.scaleY = ghostCyan.scaleY = scaleY;
		background.x = (w - bw * scaleX) / 2 + glitchX;
		background.y = (h - bh * scaleY) / 2;
		var fringe = Math.sin(elapsed * 3) * 7 + (glitching ? 6 : 0);
		ghostRed.x = background.x + fringe;
		ghostRed.y = background.y;
		ghostCyan.x = background.x - fringe;
		ghostCyan.y = background.y;
		ghostRed.alpha = (glitching ? 0.55 : 0.22) * ease;
		ghostCyan.alpha = (glitching ? 0.45 : 0.18) * ease;

		if (flashW != w || flashH != h) {
			flash.graphics.clear();
			flash.graphics.beginFill(0xFFFF1744);
			flash.graphics.drawRect(0, 0, w, h);
			flash.graphics.endFill();
			flashW = w;
			flashH = h;
		}
		flash.alpha = (1 - ease) * 0.7;

		scan.graphics.clear();
		scan.graphics.beginFill(0xFFFFFF, 0.16);
		scan.graphics.drawRect(0, (elapsed * 220) % h, w, 8);
		scan.graphics.endFill();

		slices.graphics.clear();
		if (glitching) {
			slices.graphics.beginFill(0xFFFF2A6A, 0.28);
			for (i in 0...4)
				slices.graphics.drawRect(Math.random() * 30 - 15, Math.random() * h, w, 4 + Math.random() * 16);
			slices.graphics.endFill();
		}

		var textW = Math.min(w * 0.78, 1000);
		if (textW < 200) textW = w * 0.9;
		var maxH = h * 0.72;
		if (fieldWidth != textW || fittedHeight != h) {
			fieldWidth = textW;
			fittedHeight = h;
			var previous = info.bitmapData;
			info.bitmapData = bake(textW, maxH);
			if (previous != null) previous.dispose();
            if (info.bitmapData != null) {
                viewHeight = Math.min(maxH, info.bitmapData.height);
                maxScroll = Math.max(0, info.bitmapData.height - viewHeight);
            } else {
                viewHeight = maxH;
                maxScroll = 0;
            }
            scrollY = 0;
		}

        var hover = Math.sin(elapsed * 1.5) * 5;
        info.alpha = ease;
        info.x = (w - info.width) / 2;

        if (maxScroll > 0) {
            info.y = (h - viewHeight) / 2 + hover;
            infoScrollRect.setTo(0, scrollY, info.width, viewHeight);
            info.scrollRect = infoScrollRect;
        } else {
            info.y = (h - info.height) / 2 + hover;
            info.scrollRect = null;
        }

		var buttonsY = info.y + (maxScroll > 0 ? viewHeight : info.height) + 24;
		if (buttonsY + quitButton.height > h - 16) buttonsY = h - quitButton.height - 16;

		var gap = 20.0;
		var startX = (w - (quitButton.width + resetButton.width + gap)) / 2;
		quitButton.x = startX;
		resetButton.x = startX + quitButton.width + gap;
		quitButton.y = resetButton.y = buttonsY;
		quitButton.alpha = resetButton.alpha = ease;
	}

	public function dispose() {
		if (disposed) return;
		disposed = true;
		removeEventListener(Event.ENTER_FRAME, onFrame);
		removeEventListener(Event.ADDED_TO_STAGE, onAdded);
		if (keyStage != null) {
			keyStage.removeEventListener(Event.RESIZE, onResize);
			keyStage.removeEventListener(KeyboardEvent.KEY_DOWN, onKey, true);
            keyStage.removeEventListener(MouseEvent.MOUSE_WHEEL, onWheel);
			keyStage = null;
		}
		if (parent != null) parent.removeChild(this);
		if (ownsPixels && pixels != null) pixels.dispose();
		CrashHandler.clearOverlay(this);
	}
}

// Buttons adapted from Codename Engine.
class CrashButton extends Sprite {
	static inline var PAD_X:Float = 18;
	static inline var PAD_Y:Float = 10;

	var bg:Shape;
	var baseColor:Int;
	var hoverColor:Int;
	var boxW:Float;
	var boxH:Float;

	public function new(text:String, baseColor:Int, hoverColor:Int, callback:Void->Void) {
		super();
		this.baseColor = baseColor;
		this.hoverColor = hoverColor;

		bg = new Shape();
		addChild(bg);

		var labelField = new FlxText(0, 0, 0, text, 20);
		labelField.setFormat(Paths.font("pixel.otf"), 20, 0xFFFFFFFF, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, 0xFF000000);
		labelField.borderSize = 2;
		labelField.antialiasing = false;

		boxW = labelField.width + PAD_X * 2;
		boxH = labelField.height + PAD_Y * 2;

		if (labelField.graphic != null && labelField.graphic.bitmap != null) {
			var labelBitmap = new Bitmap(labelField.graphic.bitmap.clone());
			labelBitmap.x = PAD_X;
			labelBitmap.y = PAD_Y;
			addChild(labelBitmap);
		}
		labelField.destroy();

		drawBg(baseColor);

		buttonMode = true;
		mouseChildren = false;
		addEventListener(MouseEvent.CLICK, function(e) {
			e.stopImmediatePropagation();
			callback();
		});
		addEventListener(MouseEvent.MOUSE_OVER, (_) -> drawBg(hoverColor));
		addEventListener(MouseEvent.MOUSE_OUT, (_) -> drawBg(baseColor));
	}

	function drawBg(color:Int) {
		bg.graphics.clear();
		bg.graphics.beginFill(color, 0.85);
		bg.graphics.lineStyle(2, 0xFFFFFFFF, 0.6);
		bg.graphics.drawRoundRect(0, 0, boxW, boxH, 8);
		bg.graphics.endFill();
	}
}
#end
