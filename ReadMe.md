# WAVgenerator

AutoHotkey scripts which create `.wav` files from scratch: the header and every sample are calculated and written by the script. No external libraries are needed.

## Requirements

- Windows
- [AutoHotkey](https://www.autohotkey.com/) 1.1.34 or newer from the 1.1 line, Unicode build

## Files

| File | What it is for |
|---|---|
| `WAVgenerator.ahk` | Small window which creates and plays a 10 s `.wav` file: 5 triangle tones (`q`) or 5 sine tones (`w`). `e` exits. The keys work only when the window is active. |
| `SoundBeepDemo.ahk` | Compares a generated `.wav` with the built-in `SoundBeep` command for any of the 88 piano keys. |
| `F_SoundBeep.ahk` | Shortest example: creates and plays one tone. Edit the duration and frequency at the top of the file. |
| `Lib/WAVlib.ahk` | Shared functions: create, save and play `.wav` data. |
| `Lib/PianoNotes.ahk` | List of the 88 piano keys with their names and frequencies. |
| `tests/RunTests.ahk` | Unit tests. They play no sound. |
| `20240202_Piano.csv` | Source data of the piano key list. The tests check that it matches `Lib/PianoNotes.ahk`. |
| `20240202_Piano.xlsx` | Workbook in which the piano scale and the shape of a sine period were worked out. |

Generated `.wav` files are saved next to the scripts, replace older files of the same name, and are ignored by Git.

## Format of the created files

PCM, 22 050 Hz, 16 bit, mono, with a 58-byte header. `F_WavCreate` also accepts other sampling rates and 8 bits per sample. Stereo is not supported.

`SoundBeep` does not support frequencies below 37 Hz, so piano keys 1–6 can be played only as `.wav`.

## Tests

In PowerShell, from the main folder of the project:

```powershell
& "C:\Program Files\AutoHotkey\AutoHotkey.exe" /ErrorStdOut tests\RunTests.ahk | Out-String
```

The exit code is the number of failed checks.

## Credits and license

Based on [work of jeeswg](https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV) from the AutoHotkey forum. Piano key names and frequencies come from [Wikipedia](https://en.wikipedia.org/wiki/Piano_key_frequencies).

Released under the [MIT License](LICENSE).
