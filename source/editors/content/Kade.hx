package editors.content;

class Kade {
    public static function parse(raw:String, ?fallbackName:String, ?meta:Dynamic):Dynamic {
        // Some bundled Kade charts have trailing NUL bytes.
        raw = StringTools.trim(raw);
        while (raw.length > 0 && raw.charCodeAt(raw.length - 1) == 0) raw = StringTools.rtrim(raw.substr(0, raw.length - 1));
        return convert(haxe.Json.parse(raw), fallbackName, meta);
    }
    static function positive(value:Dynamic):Float {
        var n = Std.parseFloat(Std.string(value));
        if (!Math.isFinite(n) || n <= 0) throw 'Invalid Kade BPM or scroll speed.';
        return n;
    }
    public static function convert(data:Dynamic, ?fallbackName:String, ?meta:Dynamic):Dynamic {
        if (data != null && data.song != null && !Std.isOfType(data.song, String)) data = data.song;
        if (data == null || !Std.isOfType(data.notes, Array)) throw 'Choose a Kade song chart JSON.';
        var initial = positive(data.bpm);
        var speed = positive(data.speed);
        var name:String = meta != null && meta.name != null ? meta.name : data.songName != null ? data.songName : data.song != null ? data.song : data.songId != null ? data.songId : fallbackName;
        if (name == null || StringTools.trim(name) == '') throw 'The Kade chart needs a song name.';
        var sections:Array<Dynamic> = data.notes;
        var sourceEvents:Array<Dynamic> = data.eventObjects == null ? [] : data.eventObjects;
        var changes:Array<Dynamic> = [{beat: 0.0, bpm: initial}];
        var sectionBeat = 0.0;
        for (section in sections) {
            if (section.changeBPM == true) changes.push({beat: sectionBeat, bpm: positive(section.bpm)});
            // Kade stable's timing uses four beats per section, irrespective of lengthInSteps.
            sectionBeat += 4;
        }
        for (event in sourceEvents) {
            var beat:Float = event.position;
            if (!Math.isFinite(beat) || beat < 0) throw 'Invalid Kade event beat.';
            if (event.type == 'BPM Change') {
                changes = changes.filter(function(c) return c.beat != beat);
                changes.push({beat: beat, bpm: positive(event.value)});
            }
        }
        changes.sort(function(a, b) return Reflect.compare(a.beat, b.beat));
        function timeAt(beat:Float):Float {
            var time = 0.0;
            var previous = 0.0;
            var bpm:Float = initial;
            for (change in changes) {
                if (change.beat > beat) break;
                time += (change.beat - previous) * 60000 / bpm;
                previous = change.beat; bpm = change.bpm;
            }
            return time + (beat - previous) * 60000 / bpm;
        }
        var opponent:Array<Dynamic> = [];
        var player:Array<Dynamic> = [];
        var events:Array<Dynamic> = [];
        for (change in changes) events.push({name: 'BPM Change', time: timeAt(change.beat), params: [change.bpm]});
        for (i in 0...sections.length) {
            var section = sections[i];
            events.push({name: 'Camera Movement', time: timeAt(i * 4), params: [section.mustHitSection == true ? 1 : 0]});
            var notes:Array<Array<Dynamic>> = section.sectionNotes;
            if (notes == null) throw 'Kade section is missing its notes.';
            for (note in notes) {
                var lane:Float = note[1];
                if (!Math.isFinite(lane) || lane < 0 || lane > 7 || lane != Math.floor(lane)) throw 'Only four-key Kade charts are supported.';
                var isPlayer = (lane < 4) == (section.mustHitSection == true);
                var alt = (data.chartVersion != null && (note[3] == true || note[3] == 1))
                    || (isPlayer ? section.playerAltAnim == true : section.altAnim == true || section.CPUAltAnim == true);
                (isPlayer ? player : opponent).push({time: note[0], id: Std.int(lane) % 4, sLen: note[2], type: alt ? 1 : 0});
            }
        }
        // Reuse the millisecond timeline/section builder shared with Codename imports.
        var song:Dynamic = Codename.convert({scrollSpeed: speed, stage: data.stage, noteTypes: ['Alt Animation'], events: events,
            strumLines: [
                {type: 0, characters: [data.player2 == null ? 'dad' : data.player2], notes: opponent},
                {type: 1, characters: [data.player1 == null ? 'bf' : data.player1], notes: player}
            ]}, {name: name, bpm: changes[0].bpm});
        song.gfVersion = data.gfVersion == null ? 'gf' : data.gfVersion;
        song.needsVoices = data.needsVoices != false;
        var output:Array<Dynamic> = song.events;
        var sorted = sourceEvents.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.position, b.position));
        var multiplier = 1.0;
        for (event in sorted) switch (event.type) {
            case 'BPM Change':
            case 'Scroll Speed Change':
                multiplier *= positive(event.value);
                output.push([timeAt(event.position), [['Change Scroll Speed', Std.string(multiplier), '0']]]);
            default: throw 'Unsupported Kade event type: ' + event.type;
        }
        return song;
    }
}
