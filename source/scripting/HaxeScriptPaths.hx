package;

#if sys
import sys.FileSystem;
using StringTools;

class HaxeScriptPaths
{
	public static function roots():Array<String>
	{
		var result:Array<String> = [];
		#if MODS_ALLOWED
		if (Paths.currentModDirectory != null && Paths.currentModDirectory.length > 0)
			result.push(Paths.mods(Paths.currentModDirectory + '/'));
		for (mod in Paths.getGlobalMods()) result.push(Paths.mods(mod + '/'));
		result.push(Paths.mods());
		#end
		result.push('assets/');
		return result;
	}

	public static function folders(names:Array<String>):Array<String>
	{
		var result:Array<String> = [];
		for (root in roots())
			for (prefix in ['', 'preload/'])
				for (name in names) result.push(root + prefix + name + '/');
		return result;
	}

	public static function discover(names:Array<String>):Map<String, String>
	{
		var result:Map<String, String> = [];
		for (folder in folders(names))
		{
			if (!FileSystem.exists(folder) || !FileSystem.isDirectory(folder)) continue;
			var files = FileSystem.readDirectory(folder);
			files.sort(Reflect.compare);
			for (file in files)
				if (file.endsWith('.hx') && !FileSystem.isDirectory(folder + file) && !result.exists(file))
					result.set(file, folder + file);
		}
		return result;
	}
}
#end
