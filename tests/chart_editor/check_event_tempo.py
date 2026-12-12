from pathlib import Path
import shutil
import subprocess
import tempfile

with tempfile.TemporaryDirectory(prefix="event-tempo-") as temp:
    root = Path(temp)
    shutil.copy("source/backend/EventTempoMap.hx", root)
    (root / "Song.hx").write_text("typedef SwagSong = {var bpm:Float; var notes:Array<Dynamic>; var events:Array<Dynamic>;} class Song {}")
    (root / "Check.hx").write_text(r'''
class Check {
    static function near(a:Float, b:Float, label:String) {
        if (!Math.isFinite(a) || Math.abs(a-b) > 0.00001) throw label + ': ' + a + ' != ' + b;
    }
    static function chart(events:Array<Dynamic>):Dynamic {
        return {bpm:120, notes:[{sectionBeats:4, changeBPM:false, bpm:120}], events:events};
    }
    static function main() {
        var plain = new EventTempoMap(chart([]));
        near(plain.step(2000),16,'legacy steps');
        var instant = new EventTempoMap(chart([[1000, [['BPM Change','240','']]]]));
        near(instant.step(1500),16,'instant change');
        near(instant.time(16),1500,'instant inverse');
        var ramp = new EventTempoMap(chart([[1000, [['Continuous BPM Change','240','8']]]]));
        var end = 1000 + 1000*Math.log(2);
        near(ramp.step(end),16,'ramp steps');
        near(ramp.bpm(end),240,'ramp target');
        near(ramp.time(16),end,'ramp inverse');
        near(ramp.step(500),4,'seek backwards');
        for (i in 0...80) near(ramp.time(ramp.step(i*50)),i*50,'round trip');
        var down = new EventTempoMap(chart([[0, [['Continuous BPM Change','60','8']]]]));
        near(down.bpm(down.time(8)),60,'decreasing ramp');
        var signature = new EventTempoMap(chart([[1000, [['Time Signature Change','3','8']]]]));
        near(signature.step(2000),12,'eighth-note steps');
        near(signature.beat(2000),4,'signature beats');
        near(signature.beatTime(4),2000,'beat inverse');
        near(signature.measure(2500),1.5,'signature measures');
        var interrupted = new EventTempoMap(chart([[0,[['Continuous BPM Change','240','16']]], [500,[['BPM Change','90','']]]]));
        near(interrupted.bpm(3000),90,'interrupted ramp');
        var sectionSong = chart([[1000,[['BPM Change','240','']]]]);
        sectionSong.notes.push({sectionBeats:4,changeBPM:true,bpm:60});
        var sections = new EventTempoMap(sectionSong);
        near(sections.time(16),1500,'section boundary follows events');
        near(sections.bpm(1600),60,'section BPM still works');
        var invalid = new EventTempoMap(chart([[0,[['BPM Change','NaN',''],['Time Signature Change','3','0'],['Continuous BPM Change','-1','4']]]]));
        near(invalid.step(2000),16,'invalid input ignored');
        Sys.println('PASS: tempo changes, ramps, inverse timing, seeks, signatures, section BPM and invalid input');
    }
}
''')
    subprocess.run(["haxe", "-cp", str(root), "--run", "Check"], check=True)
