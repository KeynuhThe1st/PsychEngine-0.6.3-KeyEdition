package;

/** Stops the failed game loop while the independent OpenFL crash UI remains alive. */
class CrashGame extends flixel.FlxGame {
 override function onEnterFrame(event:openfl.events.Event):Void {
  #if CRASH_HANDLER
  if (CrashHandler.blocking) return;
  try { super.onEnterFrame(event); }
  catch (error:Dynamic) { CrashHandler.present(Std.string(error), haxe.CallStack.exceptionStack(true)); }
  #else
  super.onEnterFrame(event);
  #end
 }
 override function onFocus(event:openfl.events.Event):Void {
  #if CRASH_HANDLER
  if (CrashHandler.blocking) return;
  #end
  super.onFocus(event);
 }
 override function onFocusLost(event:openfl.events.Event):Void {
  #if CRASH_HANDLER
  if (CrashHandler.blocking) return;
  #end
  super.onFocusLost(event);
 }
 override function create(event:openfl.events.Event):Void {
  #if CRASH_HANDLER
  if (CrashHandler.blocking) return;
  try { super.create(event); }
  catch (error:Dynamic) { CrashHandler.present(Std.string(error), haxe.CallStack.exceptionStack(true)); }
  #else
  super.create(event);
  #end
 }
}
