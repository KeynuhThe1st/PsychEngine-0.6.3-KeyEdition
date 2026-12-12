package editors.content;

class Codename {
    static function number(value:Dynamic, label:String, positive:Bool = false):Float {
        var n = Std.parseFloat(Std.string(value));
        if (!Math.isFinite(n) || (positive ? n <= 0 : n < 0)) throw 'Invalid ' + label + '.';
        return n;
    }

    public static function convert(chart:Dynamic, metadata:Dynamic):Dynamic {
        if (chart == null || !Std.isOfType(chart.strumLines, Array)) throw 'Choose a Codename chart JSON.';
        var meta:Dynamic = metadata == null ? chart.meta : metadata;
        if (meta == null || meta.name == null) throw 'Choose the matching Codename metadata JSON.';
        var bpm = number(meta.bpm, 'BPM', true);
        var beats = meta.beatsPerMeasure == null ? 4.0 : number(meta.beatsPerMeasure, 'beats per measure', true);
        if (meta.stepsPerBeat != null && meta.stepsPerBeat != 4) throw 'Only four steps per beat are supported.';
        var song:Dynamic = {song: meta.name, bpm: bpm, speed: number(chart.scrollSpeed, 'scroll speed', true),
            player1: 'bf', player2: 'dad', gfVersion: 'gf', stage: chart.stage == null ? 'stage' : chart.stage,
            needsVoices: true, format: 'psych_v1', notes: [], events: []};
        var lines:Array<Dynamic> = chart.strumLines;
        var notes:Array<Dynamic> = [];
        var types:Array<String> = chart.noteTypes == null ? [] : chart.noteTypes;
        var seen = new Map<Int, Bool>();
        var end = 0.0;
        for (line in lines) {
            var side:Int = line.type;
            if (side < 0 || side > 2 || seen.exists(side)) throw 'Only one opponent, player and additional strum line are supported.';
            seen.set(side, true);
            if (line.keyCount != null && line.keyCount != 4) throw 'Only four-key strum lines are supported.';
            var chars:Array<String> = line.characters;
            if (chars != null && chars.length > 1) throw 'Multiple characters on one strum line are not supported.';
            if (chars != null && chars.length > 0) Reflect.setField(song, side == 1 ? 'player1' : side == 0 ? 'player2' : 'gfVersion', chars[0]);
            var source:Array<Dynamic> = line.notes;
            if (source == null) continue;
            for (note in source) {
                if (side == 2) throw 'Notes on additional strum lines are not supported.';
                var time = number(note.time, 'note time');
                var lane = number(note.id, 'note lane');
                if (lane > 3 || lane != Math.floor(lane)) throw 'Only note lanes 0 through 3 are supported.';
                var sustain = note.sLen == null ? 0 : number(note.sLen, 'sustain length');
                var type = note.type == null ? 0 : number(note.type, 'note type');
                if (type != Math.floor(type) || type > types.length) throw 'Invalid note type index.';
                notes.push([time, Std.int(lane) + (side == 1 ? 0 : 4), sustain, type == 0 ? '' : types[Std.int(type) - 1]]);
                end = Math.max(end, time + sustain);
            }
        }
        notes.sort(function(a, b) return Reflect.compare(a[0], b[0]));
        var events:Array<Dynamic> = chart.events == null ? [] : chart.events.copy();
        for (event in events) end = Math.max(end, number(event.time, 'event time'));
        events.sort(function(a, b) return Reflect.compare(a.time, b.time));
        var boundaries:Array<Float> = [0];
        for (event in events) if (['BPM Change', 'Camera Movement', 'Time Signature Change', 'Alt Animation Toggle'].indexOf(event.name) >= 0 && boundaries.indexOf(event.time) < 0) boundaries.push(event.time);
        boundaries.sort(Reflect.compare);
        var time = 0.0;
        var eventIndex = 0;
        var noteIndex = 0;
        var boundaryIndex = 1;
        var mustHit = false;
        var alt = false;
        var sections:Array<Dynamic> = song.notes;
        var outputEvents:Array<Dynamic> = song.events;
        while (time <= end) {
            var changed = false;
            while (eventIndex < events.length && events[eventIndex].time <= time) {
                var event = events[eventIndex++];
                var p:Array<Dynamic> = event.params == null ? [] : event.params;
                switch (event.name) {
                    case 'BPM Change': bpm = number(p[0], 'BPM', true); changed = true;
                    case 'Time Signature Change': beats = number(p[0], 'beats per measure', true);
                    case 'Camera Movement':
                        var index = Std.int(number(p[0], 'camera target'));
                        if (index >= lines.length || lines[index].type == 2) throw 'Unsupported camera target.';
                        mustHit = lines[index].type == 1;
                    case 'Alt Animation Toggle': alt = p[0] == true || p[1] == true;
                    default:
                }
            }
            var next = time + beats * 60000 / bpm;
            while (boundaryIndex < boundaries.length && boundaries[boundaryIndex] <= time) boundaryIndex++;
            if (boundaryIndex < boundaries.length) next = Math.min(next, boundaries[boundaryIndex]);
            if (next <= time || sections.length >= 100000) throw 'Chart timing exceeds supported limits.';
            var section:Dynamic = {sectionNotes: [], sectionBeats: (next - time) * bpm / 60000,
                mustHitSection: mustHit, gfSection: false, altAnim: alt, changeBPM: changed, bpm: bpm, typeOfSection: 0};
            var sectionNotes:Array<Dynamic> = section.sectionNotes;
            while (noteIndex < notes.length && notes[noteIndex][0] < next) sectionNotes.push(notes[noteIndex++]);
            sections.push(section);
            time = next;
        }
        for (event in events) {
            var p:Array<Dynamic> = event.params == null ? [] : event.params;
            var converted:Array<Dynamic> = null;
            switch (event.name) {
                case 'BPM Change', 'Camera Movement', 'Time Signature Change', 'Alt Animation Toggle':
                case 'Add Camera Zoom': converted = ['Add Camera Zoom', p[1] == 'camGame' ? Std.string(p[0]) : '0', p[1] == 'camHUD' ? Std.string(p[0]) : '0'];
                case 'Play Animation':
                    var index = Std.int(number(p[0], 'animation target'));
                    if (index >= lines.length) throw 'Invalid animation target.';
                    converted = ['Play Animation', Std.string(p[1]), lines[index].type == 1 ? 'bf' : lines[index].type == 0 ? 'dad' : 'gf'];
                default:
                    var split = Math.ceil(p.length / 2);
                    converted = [event.name, p.slice(0, split).join(','), p.slice(split).join(',')];
            }
            if (converted != null) outputEvents.push([event.time, [converted]]);
        }
        return song;
    }
}
