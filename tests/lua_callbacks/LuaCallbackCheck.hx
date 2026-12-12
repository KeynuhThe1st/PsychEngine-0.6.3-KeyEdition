import llua.Lua;
import llua.LuaL;
import llua.State;

class LuaCallbackCheck
{
	static function check(ok:Bool, message:String) {
		if (!ok) throw message;
	}

	static function invoke(state:State, name:String):Dynamic {
		Lua.getglobal(state, name);
		Lua.pushstring(state, 'cursor update');
		check(Lua.pcall(state, 1, 1, 0) == 0, 'Lua call failed: ' + Lua.tostring(state, -1));
		var result = llua.Convert.fromLua(state, -1);
		Lua.pop(state, 1);
		return result;
	}

	static function main() {
		var a = LuaL.newstate();
		var b = LuaL.newstate();
		LuaL.openlibs(b);
		Lua.init_callbacks(a);
		Lua.init_callbacks(b);
		// Reproduce the old registrations: B replaces A's closure globally.
		Lua_helper.add_callback(a, 'oldRunHaxeCode', function(code:String):Dynamic {
			Lua.pushnil(a);
			return null;
		});
		Lua_helper.add_callback(b, 'oldRunHaxeCode', function(code:String):Dynamic {
			Lua.pushnil(b);
			return null;
		});
		for (i in 0...8) invoke(a, 'oldRunHaxeCode');
		check(Lua.gettop(b) == 8, 'Expected old callback to leak onto B stack');
		Lua.settop(b, 0);
		Lua_helper.callbacks.remove('oldRunHaxeCode');
		Sys.println('Reproduced old cross-script stack leak.');

		var first = new LuaCallbackRegistry(a);
		var second = new LuaCallbackRegistry(b);
		var firstCalls = 0;
		var secondCalls = 0;
		first.add('runHaxeCode', function(code:String):Dynamic {
			firstCalls++;
			Lua.pushnil(a); // Existing engine callbacks can explicitly push nil.
			return null;
		});
		second.add('runHaxeCode', function(code:String):Dynamic {
			secondCalls++;
			return null; // Implicit null must also return nil, not the argument.
		});
		for (fps in [60, 120, 144, 240]) {
			for (frame in 0...fps * 600) {
				check(invoke(a, 'runHaxeCode') == null, 'Wrong A return');
				check(invoke(b, 'runHaxeCode') == null, 'Wrong B return');
				check(Lua.gettop(a) == 0 && Lua.gettop(b) == 0, 'Stack leaked');
			}
			Sys.println('Passed 10 minutes of calls at ' + fps + ' FPS.');
		}
		check(firstCalls == secondCalls && firstCalls > 0, 'Callback ownership mismatch');
		first.add('nested', function(code:String):Dynamic { return invoke(b, 'runHaxeCode'); });
		check(invoke(a, 'nested') == null, 'Nested callback failed');
		check(Lua.gettop(a) == 0 && Lua.gettop(b) == 0, 'Nested call leaked');
		first.destroy();
		Lua.close(a);
		check(invoke(b, 'runHaxeCode') == null, 'Closing A broke B');
		if (Sys.args().length > 0) {
			var path = Sys.args()[0];
			check(LuaL.loadfile(b, path) == 0, 'Mod Lua syntax: ' + Lua.tostring(b, -1));
			Lua.pop(b, 1);
			var script = StringTools.replace(sys.io.File.getContent(path), '\r\n', '\n');
			var start = script.indexOf('-- Preserve the 60 FPS cursor effect');
			var end = script.indexOf('\nend\n\nfunction opponentNoteHit', start);
			check(start >= 0 && end > start, 'Cursor update block not found');
			var block = script.substring(start, end);
			for (fps in [60, 120, 144, 240]) {
				var code = 'local cursorElapsed = 0; local cursorInterval = 1 / 60; local updates = 0; '
					+ 'runHaxeCode = function(code) updates = updates + 1 end; '
					+ 'local function update(elapsed)\n' + block + '\nend\n'
					+ 'for i = 1, ' + fps * 10 + ' do update(1 / ' + fps + ') end; '
					+ 'assert(updates == 600, "Cursor count: " .. updates); return updates;';
				check(LuaL.dostring(b, code) == 0, 'Cursor timing: ' + Lua.tostring(b, -1));
				Lua.pop(b, 1);
			}
			Sys.println('Mod Lua syntax and cursor timing at 60/120/144/240 FPS passed.');
		}
		second.destroy();
		Lua.close(b);
		check(!Lua_helper.callbacks.keys().hasNext(), 'Callback registrations leaked');
		Sys.println('Callback isolation, nil returns, nested calls and cleanup passed.');
	}
}
