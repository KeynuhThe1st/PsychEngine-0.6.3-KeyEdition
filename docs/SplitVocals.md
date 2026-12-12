# Split vocals

KeyEdition supports Psych Engine 1.0.4 vocal stems. Put these files next to
`Inst.ogg` in `mods/<your-mod>/songs/<song-name>/` (or `assets/songs/<song-name>/`):

- `Voices-Player.ogg`: player vocals, muted on player misses.
- `Voices-Opponent.ogg`: opponent vocals, unaffected by player misses.

If the player stem is absent, the engine falls back to `Voices.ogg`.
The opponent stem is optional. Songs with `needsVoices: false` load neither.
Gameplay, Freeplay previews, and chart editor playtests support both tracks.
Gameplay and the chart editor also recognize the optional character JSON
`vocals_file` suffix, such as `"vocals_file": "BF"` for `Voices-BF.ogg`.
Freeplay previews use the standard Player/Opponent names.
