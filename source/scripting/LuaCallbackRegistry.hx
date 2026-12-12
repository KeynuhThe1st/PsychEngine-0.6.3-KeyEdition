package;

import llua.Lua;
import llua.State;

class LuaCallbackRegistry
{
	static var nextId:Int = 0;
	var prefix:String;
	var names:Array<String> = [];
	var state:State;

	public function new(state:State)
	{
		this.state = state;
		prefix = '__keyedition_lua_' + nextId++ + '_';
	}

	public function add(name:String, callback:Dynamic):Void
	{
		var key = prefix + name;
		if (names.indexOf(key) < 0) names.push(key);
		Lua_helper.add_callback(state, key, Reflect.makeVarArgs(function(args:Array<Dynamic>):Dynamic {
			var result:Dynamic = Reflect.callMethod(null, callback, args);
			// linc_luajit returns one stack value even when the callback returns null.
			if (result == null) Lua.pushnil(state);
			return result;
		}));
		// The C closure retains the unique key; Lua scripts keep their usual API names.
		Lua.getglobal(state, key);
		Lua.setglobal(state, name);
		Lua.pushnil(state);
		Lua.setglobal(state, key);
	}

	public function destroy():Void
	{
		for (key in names) Lua_helper.callbacks.remove(key);
		names = [];
		state = null;
	}
}
