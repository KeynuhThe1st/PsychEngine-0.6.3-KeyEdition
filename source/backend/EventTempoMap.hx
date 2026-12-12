package;

private typedef TempoSegment = {
	var time:Float;
	var step:Float;
	var beat:Float;
	var measure:Float;
	var bpm:Float;
	var slope:Float;
	var stepsPerBeat:Float;
	var beatsPerMeasure:Float;
}

/** Analytic tempo ramps: BPM is linear in musical steps, as in Codename. */
class EventTempoMap {
	public var segments:Array<TempoSegment> = [];
	public function new(song:Song.SwagSong) {
		var events:Array<{time:Float, name:String, a:Float, b:Float, order:Int}> = [];
		if (song.events != null) for (group in song.events) for (event in (cast group[1]:Array<Dynamic>)) {
			var name:String = event[0];
			if (['BPM Change', 'Continuous BPM Change', 'Time Signature Change'].indexOf(name) < 0) continue;
			var a = Std.parseFloat(Std.string(event[1]));
			var b = Std.parseFloat(Std.string(event[2]));
			if (!Math.isFinite(a) || a <= 0) continue;
			if (name == 'Time Signature Change' && (!Math.isFinite(b) || b <= 0 || b > 16)) continue;
			if (name == 'Continuous BPM Change' && (!Math.isFinite(b) || b <= 0)) b = 4;
			var time:Float = group[0];
			if (Math.isFinite(time)) events.push({time:Math.max(0, time), name:name, a:a, b:b, order:events.length});
		}
		events.sort(function(a,b) return a.time == b.time ? a.order - b.order : a.time < b.time ? -1 : 1);
		var current:TempoSegment = {time:0, step:0, beat:0, measure:0, bpm:song.bpm, slope:0, stepsPerBeat:4, beatsPerMeasure:4};
		segments.push(current);
		var section = 0;
		var sectionStep:Float = 0;
		var index = 0;
		var rampEnd = Math.POSITIVE_INFINITY;
		while (section < song.notes.length || index < events.length || Math.isFinite(rampEnd)) {
			var sectionTime = section < song.notes.length ? timeAt(current, sectionStep) : Math.POSITIVE_INFINITY;
			var eventTime = index < events.length ? events[index].time : Math.POSITIVE_INFINITY;
			var nextTime = Math.min(sectionTime, Math.min(eventTime, rampEnd));
			if (!Math.isFinite(nextTime)) break;
			var delta = stepsAt(current, nextTime);
			var next:TempoSegment = {time:nextTime, step:current.step + delta, beat:current.beat + delta / current.stepsPerBeat,
				measure:current.measure + delta / current.stepsPerBeat / current.beatsPerMeasure,
				bpm:current.bpm + current.slope * delta, slope:current.slope, stepsPerBeat:current.stepsPerBeat, beatsPerMeasure:current.beatsPerMeasure};
			if (nextTime == rampEnd) { next.slope = 0; rampEnd = Math.POSITIVE_INFINITY; }
			if (nextTime == sectionTime) {
				var sec = song.notes[section++];
				if (sec.changeBPM && sec.bpm > 0) { next.bpm = sec.bpm; next.slope = 0; rampEnd = Math.POSITIVE_INFINITY; }
				var beats:Null<Float> = sec.sectionBeats;
				sectionStep += Math.round((beats == null || beats <= 0 ? 4 : beats) * 4);
			}
			while (index < events.length && events[index].time == nextTime) {
				var event = events[index++];
				next.slope = 0;
				rampEnd = Math.POSITIVE_INFINITY;
				switch(event.name) {
					case 'BPM Change': next.bpm = event.a;
					case 'Time Signature Change': next.beatsPerMeasure = event.a; next.stepsPerBeat = 16 / event.b;
					case 'Continuous BPM Change':
						next.slope = (event.a - next.bpm) / event.b;
						if (Math.abs(next.slope) > 0.000000001) rampEnd = timeAt(next, next.step + event.b);
				}
			}
			segments.push(next);
			current = next;
		}
	}
	function at(time:Float):TempoSegment {
		var result = segments[0];
		for (segment in segments) { if (segment.time > time) break; result = segment; }
		return result;
	}
	static function stepsAt(s:TempoSegment, time:Float):Float {
		var rate = s.stepsPerBeat / 60000;
		return Math.abs(s.slope) < 0.000000001 ? (time - s.time) * s.bpm * rate : s.bpm * (Math.exp(s.slope * rate * (time - s.time)) - 1) / s.slope;
	}
	static function timeAt(s:TempoSegment, step:Float):Float {
		var delta = step - s.step;
		if (Math.abs(s.slope) < 0.000000001) return s.time + delta * 60000 / s.stepsPerBeat / s.bpm;
		var ratio = 1 + delta * s.slope / s.bpm;
		return ratio <= 0 ? Math.POSITIVE_INFINITY : s.time + Math.log(ratio) * 60000 / s.stepsPerBeat / s.slope;
	}
	public function step(time:Float):Float { var s = at(time); return s.step + stepsAt(s, time); }
	public function beat(time:Float):Float { var s = at(time); return s.beat + stepsAt(s, time) / s.stepsPerBeat; }
	public function measure(time:Float):Float { var s = at(time); return s.measure + stepsAt(s, time) / s.stepsPerBeat / s.beatsPerMeasure; }
	public function bpm(time:Float):Float { var s = at(time); return s.bpm + s.slope * stepsAt(s, time); }
	public function stepsPerBeat(time:Float):Float { return at(time).stepsPerBeat; }
	public function time(step:Float):Float {
		var result = segments[0];
		for (s in segments) { if (s.step > step) break; result = s; }
		return timeAt(result, step);
	}
	public function beatTime(beat:Float):Float {
		var result = segments[0];
		for (s in segments) { if (s.beat > beat) break; result = s; }
		return timeAt(result, result.step + (beat - result.beat) * result.stepsPerBeat);
	}
}
