package;

#if (hscript && sys)
import FunkinLua.HScript;
import sys.io.File;

class FunkinHaxe
{
	public var scriptName:String;
	public var ready:Bool = false;
	var runtime:HScript;
	var failedCallbacks:Map<String, Bool> = [];

	public function new(path:String)
	{
		scriptName = path;
		runtime = new HScript();
		runtime.variables.set('Math', Math);
		runtime.variables.set('Std', Std);
		runtime.variables.set('FlxText', flixel.text.FlxText);
		runtime.variables.set('Function_Continue', FunkinLua.Function_Continue);
		runtime.variables.set('Function_Stop', FunkinLua.Function_Stop);
		runtime.variables.set('Function_StopLua', FunkinLua.Function_StopLua);
		runtime.variables.set('add', PlayState.instance.add);
		runtime.variables.set('remove', PlayState.instance.remove);
		runtime.variables.set('addHaxeLibrary', function(name:String, pack:String = '') {
			var resolved = Type.resolveClass(pack.length > 0 ? pack + '.' + name : name);
			if (resolved == null) throw 'Unknown compiled class: ' + pack + '.' + name;
			runtime.variables.set(name, resolved);
		});
		try {
			runtime.execute(File.getContent(path));
			ready = true;
		} catch (error:Dynamic) {
			trace(path + ': ' + error);
		}
	}

	public function set(name:String, value:Dynamic):Void runtime.variables.set(name, value);

	public function call(name:String, args:Array<Dynamic>):Dynamic
	{
		if (!ready || failedCallbacks.exists(name)) return FunkinLua.Function_Continue;
		var callback = runtime.variables.get(name);
		if (callback == null || !Reflect.isFunction(callback)) return FunkinLua.Function_Continue;
		try {
			var result = Reflect.callMethod(null, callback, args);
			return result == null ? FunkinLua.Function_Continue : result;
		} catch (error:Dynamic) {
			failedCallbacks.set(name, true);
			trace(scriptName + ' [' + name + ']: ' + error);
		}
		return FunkinLua.Function_Continue;
	}
}
#end
