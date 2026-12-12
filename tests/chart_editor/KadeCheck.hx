import editors.content.Kade;
class KadeCheck {
    static function check(ok:Bool, message:String) { if (!ok) throw message; }
    static function main() {
        var data:Dynamic = haxe.Json.parse('{"song":{"song":"Test","chartVersion":"KE1","bpm":120,"speed":2,"notes":[{"mustHitSection":false,"CPUAltAnim":true,"sectionNotes":[[0,0,100,false],[100,5,0,true]]},{"mustHitSection":true,"playerAltAnim":true,"sectionNotes":[[1500,2,200,false]]}],"eventObjects":[{"type":"BPM Change","position":0,"value":120},{"type":"BPM Change","position":2,"value":240},{"type":"Scroll Speed Change","position":3,"value":2},{"type":"Scroll Speed Change","position":4,"value":0.5}]}}');
        var song:Dynamic = Kade.convert(data);
        var first:Array<Dynamic> = song.notes[0].sectionNotes[0];
        var second:Array<Dynamic> = song.notes[0].sectionNotes[1];
        check(first[1] == 4 && first[2] == 100 && first[3] == 'Alt Animation', 'CPU side, sustain and alternate animation');
        check(second[1] == 1 && second[3] == 'Alt Animation', 'cross-side per-note animation');
        check(song.notes[0].sectionBeats == 2 && song.notes[1].bpm == 240, 'mid-section beat BPM conversion');
        check(song.notes[2].mustHitSection, 'camera section at 1500ms');
        var third:Array<Dynamic> = song.notes[2].sectionNotes[0];
        check(third[3] == 'Alt Animation', 'player alternate animation');
        var events:Array<Array<Dynamic>> = song.events;
        check(events[0][0] == 1250 && events[1][0] == 1500, 'scroll event timestamps across BPM change');
        var values:Array<Array<Dynamic>> = events[1][1];
        check(values[0][1] == '1', 'cumulative scroll multiplier');
        var reloaded = ChartFormat.parseJSON(haxe.Json.stringify({song: ChartFormat.legacyCopy(song)}));
        check(reloaded.notes[0].sectionNotes[0][1] == 4, 'saved lane round trip');
        check(Kade.convert(data, null, {name: 'Display Name'}).song == 'Display Name', 'Kade metadata name');
        for (path in Sys.args()) {
            var real = Kade.parse(sys.io.File.getContent(path), 'fixture');
            check(real.notes.length > 0, 'real chart sections');
            ChartFormat.legacyCopy(real);
        }
        Sys.println('PASS: Kade sides, alternates, sustains, BPM, scroll changes, metadata, save round trip and ' + Sys.args().length + ' source charts');
    }
}
