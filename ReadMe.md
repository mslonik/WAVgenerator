# WAVgenerator

AutoHotkey scripts which create `.wav` files from scratch: the header and every sample are calculated and written by the script. No external libraries are needed.

## Requirements

- Windows
- [AutoHotkey](https://www.autohotkey.com/) 2.0 or newer

The last version for AutoHotkey 1.1 is available under the tag `v1.1.0`.

## Files

| File | What it is for |
|---|---|
| `WAVgenerator.ahk` | Main script: piano keyboard which plays tones and saves them as `.wav` files. See [WAVgenerator window](#wavgenerator-window). |
| `ToneDemo.ahk` | Small window which creates and plays a 10 s `.wav` file: 5 triangle tones (`q`) or 5 sine tones (`w`). `e` exits. The keys work only when the window is active. |
| `F_SoundBeep.ahk` | Shortest example: creates and plays one tone. Edit the duration and frequency at the top of the file. |
| `Lib/WAVlib.ahk` | Shared functions: create, save, load and play `.wav` data. |
| `Lib/PianoNotes.ahk` | List of the 88 piano keys with their names and frequencies. |
| `Images/WAVgenerator.png` | Screenshot used in this file. |
| `Icons/MusicalNote.ico` | Icon of `WAVgenerator.ahk`. Its license is in `Icons/LICENSE.txt`. |
| `tests/RunTests.ahk` | Unit tests. They play no sound. |
| `20240202_Piano.csv` | Source data of the piano key list. The tests check that it matches `Lib/PianoNotes.ahk`. |
| `20240202_Piano.xlsx` | Workbook in which the piano scale and the shape of a sine period were worked out. |

Generated `.wav` files are saved next to the scripts and replace older files of the same name. `WAVgenerator.ahk` names them after the key number, note, frequency and duration, e.g. `61_A5_880_0000_Hz_1000_ms.wav` or `62_A♯5-B♭5_932_3275_Hz_1000_ms.wav`. If the frequency does not belong to any piano key, the name is shorter, e.g. `1000_Hz_2500_ms.wav`. For triangle and square waves the name of the wave is added at the end, e.g. `61_A5_880_0000_Hz_1000_ms_square.wav`.

In version `v1.1.0` `WAVgenerator.ahk` was called `SoundBeepDemo.ahk`, and `ToneDemo.ahk` was called `WAVgenerator.ahk`.

## WAVgenerator window

![WAVgenerator window with piano key 61 A5 selected](Images/WAVgenerator.png)

### Piano keys

The window shows all 88 keys of a piano. Click a key to select it and play its tone. The selected key is blue.

| Key | Label |
|---|---|
| White | Key number, counted from the left, and note name, e.g. `61`, `A5` |
| Black | Key number and both names of the note, e.g. `62`, `A♯5`, `B♭5` |

The digit in the note name is the octave: `C4` is middle C, and `A4` (440 Hz) is the usual tuning note. Hover over a key to see its label in a tooltip.

### Controls

| Control | What it does |
|---|---|
| List of notes (left) | Selects a piano key without playing it. Each item contains the key number, note name and frequency in Hz. It is empty if the selected frequency does not belong to any key. |
| `Save 1 s wav` | Saves the selected tone to a `.wav` file, without playing it. The path of the file appears at the bottom of the window. |
| ⓘ | Shows the folder in which the files are saved: the folder of the script. |
| `Sound for 1 s` | Plays the selected tone without saving it. |
| `Frequency [Hz]` | Frequency from 20 to 20 000 Hz. Select a whole number from the list or type any value, e.g. `440.5`. After a piano key is selected, it shows the exact frequency of the key. |
| `Time [s]` | Length of the tone, from 0.1 to 10 s. It also applies to clicked piano keys, and is shown on both buttons. |
| `Wave` | Shape of the wave: `sine` (default), `triangle` or `square`. It also applies to clicked piano keys. |

## Format of the created files

PCM, 22 050 Hz (44 100 Hz for tones above 10 kHz and for triangle and square waves made by `WAVgenerator.ahk`), 16 bit, mono, with a 58-byte header. The volume is one half of the maximum, exactly as for the AutoHotkey command `SoundBeep`. `F_WavCreate` also accepts other sampling rates and 8 bits per sample. Stereo is not supported.

## Use in other projects

Files from the folder `Lib` do not depend on the rest of the project. [Hotstrings](https://github.com/mslonik/Hotstrings) uses a copy of both for its sounds. Changes are made here and then copied.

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
