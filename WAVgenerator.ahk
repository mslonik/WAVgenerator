;	Create .wav files. Based on work of jeeswg: https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV
;	Ammended by mslonik on 2024-02-04.

#Requires AutoHotkey v2.0
#SingleInstance Force		; Only one instance of this script may run at a time!

#Include Lib\WAVlib.ahk

oGui := Gui("-Resize -MaximizeBox", "WAVgenerator")
oGui.AddButton("w200", "Triangle waves (q)").OnEvent("Click", F_Triangle)
oGui.AddButton("w200", "Sine waves (w)").OnEvent("Click", F_Sine)
oGui.AddButton("w200", "Exit (e)").OnEvent("Click", F_Exit)
oGui.OnEvent("Close", (*) => ExitApp())
oGui.Show("Center AutoSize")

HotIfWinActive("ahk_id " . oGui.Hwnd)		;hotkeys work only if the window is active, so they do not block typing in other applications
Hotkey("q", F_Triangle)
Hotkey("w", F_Sine)
Hotkey("e", F_Exit)
HotIfWinActive()

;==================================================

F_Exit(*)
{
	MsgBox(A_ScriptName . "`n`nBye!", A_ScriptDir, "Iconi T5")
	ExitApp
}

;==================================================
;5 tones, 2 s each: 43.2, 86.4, 129.6, 172.8, 216 Hz
F_Triangle(*)
{
	F_Sweep("tri", 43.2, 43.2)
}

;==================================================
;5 tones, 2 s each, starting from middle C: 261.63, 281.63, ... 341.63 Hz
F_Sine(*)
{
	F_Sweep("sin", 261.63, 20)
}

;==================================================

F_Sweep(vType, vFreq, vFreqStep)
{
	Critical		;the next click or hotkey waits, so the last one is heard
	oWav := F_WavCreate(10000)
	Loop 5
		F_WavTone(oWav, vFreq + (A_Index - 1) * vFreqStep, vType, (A_Index - 1) * 2000, 2000)
	F_WavSave(oWav, A_ScriptDir . "\" . FormatTime(, "yyyyMMdd_HHmm") . "_WAVgenerator_" . vType . ".wav")
	F_WavPlay(oWav)
}
