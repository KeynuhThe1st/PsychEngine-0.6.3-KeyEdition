# Codename-inspired chart events

The chart editor keeps its existing appearance and two value fields. Its event
dropdown includes all 14 names in Codename's default list. `Add Camera Zoom` and
`Play Animation` retain their existing Psych inputs for compatibility.

| Event | Value 1 | Value 2 |
| --- | --- | --- |
| HScript Call | Function name | Comma-separated strings, or a JSON array for typed arguments |
| Camera Movement | Dad/BF/GF (0/1/2), or `auto` | `false` snaps; blank uses normal camera following |
| Camera Position | X | Y; leave both fields blank to resume section following |
| Add Camera Zoom | Game zoom addition | HUD zoom addition (existing Psych behavior) |
| Camera Bop | Strength, default 1 | Unused |
| Camera Zoom | Target zoom | Camera and duration in steps, e.g. `camHUD,4` |
| Camera Modulo Change | Interval, default 4; 0 disables automatic bops | Strength, unit, offset, e.g. `1,BEAT,0`; units: BEAT, STEP, MEASURE |
| Camera Flash | Color, e.g. `#FFFFFF` | Steps, camera, reversed, e.g. `4,camHUD,false` |
| BPM Change | Target BPM | Unused |
| Continuous BPM Change | Target BPM | Duration in steps, default 4 |
| Time Signature Change | Beats per measure | Denominator, e.g. 4 or 8 |
| Scroll Speed Change | Absolute chart speed | Duration in steps, default 0 |
| Alt Animation Toggle | Dad/BF/GF (0/1/2) | Sing and idle booleans, e.g. `true,false`; `false` disables both |
| Play Animation | Animation name | Dad/BF/GF (existing Psych behavior) |

These are KeyEdition's two-field equivalents, not Codename's multi-parameter
event serialization. Camera zoom and scroll transitions use linear easing.
Scroll events respect the player's constant-speed setting; flashes respect the
flashing-lights preference. HScript Call invokes loaded gameplay HScript files.

Tempo events are mapped before playback, including events.json, so seeking and
beat/step callbacks use the same timing. Continuous changes interpolate BPM over
musical steps. A subsequent tempo event or explicit section BPM change interrupts
an active ramp. Time signatures change beat and measure timing; chart sections
retain their explicitly configured step lengths. Tempo changes preserve note
timestamps in the editor and update their grid positions.
