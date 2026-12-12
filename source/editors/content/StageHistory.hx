package editors.content;

/** Bounded document history; a new edit after undo drops the redo branch. */
class StageHistory
{
    var entries:Array<String> = [];
    var cursor:Int = -1;
    public function new() {}
    public function push(value:String):Void {
        if(cursor >= 0 && entries[cursor] == value) return;
        entries.resize(cursor + 1);
        entries.push(value);
        if(entries.length > 100) entries.shift();
        cursor = entries.length - 1;
    }
    public function undo():String {
        if(cursor <= 0) return null;
        return entries[--cursor];
    }
    public function redo():String {
        if(cursor >= entries.length - 1) return null;
        return entries[++cursor];
    }
}
