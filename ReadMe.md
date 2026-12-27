# WAVgenerator

AutoHotkey scripts which create `.wav` files from scratch: the header and every sample are calculated and written by the script. No external libraries are needed.

## Requirements

- Windows
- [AutoHotkey](https://www.autohotkey.com/) 2.0 or newer

The last version for AutoHotkey 1.1 is available under the tag `v1.1.0`.

## Files

| File | What it is for |
|---|---|
| `WAVgenerator.ahk` | Piano keyboard with all 88 keys. Click a key to play it, or select a note from the list. The buttons save the selected note as a 1 s `.wav` file, or play it with the built-in `SoundBeep` for comparison. |
| `ToneDemo.ahk` | Small window which creates and plays a 10 s `.wav` file: 5 triangle tones (`q`) or 5 sine tones (`w`). `e` exits. The keys work only when the window is active. |
| `F_SoundBeep.ahk` | Shortest example: creates and plays one tone. Edit the duration and frequency at the top of the file. |
| `Lib/WAVlib.ahk` | Shared functions: create, save and play `.wav` data. |
| `Lib/PianoNotes.ahk` | List of the 88 piano keys with their names and frequencies. |
| `Icons/MusicalNote.ico` | Icon of `WAVgenerator.ahk`. Its license is in `Icons/LICENSE.txt`. |
| `tests/RunTests.ahk` | Unit tests. They play no sound. |
| `.vscode/launch.json` | Debugger settings for Visual Studio Code. |
| `20240202_Piano.csv` | Source data of the piano key list. The tests check that it matches `Lib/PianoNotes.ahk`. |
| `20240202_Piano.xlsx` | Workbook in which the piano scale and the shape of a sine period were worked out. |

Generated `.wav` files are saved next to the scripts, replace older files of the same name, and are ignored by Git. `WAVgenerator.ahk` names them after the key number, note, frequency and duration, e.g. `61_A5_880_0000 Hz_1000_ms.wav` or `62_A♯5-B♭5_932_3275 Hz_1000_ms.wav`.

In version `v1.1.0` `WAVgenerator.ahk` was called `SoundBeepDemo.ahk`, and `ToneDemo.ahk` was called `WAVgenerator.ahk`.

## Format of the created files

PCM, 22 050 Hz, 16 bit, mono, with a 58-byte header. `F_WavCreate` also accepts other sampling rates and 8 bits per sample. Stereo is not supported.

`SoundBeep` does not support frequencies below 37 Hz, so piano keys 1–6 can be played only as `.wav`.

## Tests

In PowerShell, from the main folder of the project:

```powershell
& "C:\Program Files\AutoHotkey\v2\AutoHotkey.exe" /ErrorStdOut tests\RunTests.ahk | Out-String
```

The exit code is the number of failed checks.

## Credits and license

Based on [work of jeeswg](https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV) from the AutoHotkey forum. Piano key names and frequencies come from [Wikipedia](https://en.wikipedia.org/wiki/Piano_key_frequencies).

The icon is "Musical note" from [Fluent Emoji](https://github.com/microsoft/fluentui-emoji) by Microsoft, MIT License.

Released under the [MIT License](LICENSE).
