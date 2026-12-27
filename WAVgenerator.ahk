;	Create .wav files. Based on work of jeeswg: https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV
;	Ammended by mslonik on 2024-02-04.

#Requires AutoHotkey v1.1.34+ 		; Displays an error and quits if a version requirement is not met.
#SingleInstance, 		force		; Only one instance of this script may run at a time!
#NoEnv  							; Recommended for performance and compatibility with future AutoHotkey releases.
#Warn  							; Enable warnings to assist with detecting common errors.
SetBatchLines, 		-1			; Full speed; otherwise calculation of samples takes several times longer.
SetWorkingDir, 		% A_ScriptDir	; Ensures a consistent starting directory.

vWav			:= ""

Gui, WAVgenerator: New, 		-Resize -MaximizeBox +HwndhWAVgenerator
Gui, WAVgenerator: Add,			Button,	w200 gF_Triangle, Triangle waves (q)
Gui, WAVgenerator: Add,			Button,	w200 gF_Sine, Sine waves (w)
Gui, WAVgenerator: Add,			Button,	w200 gF_Exit, Exit (e)
Gui, WAVgenerator: Show, 		Center AutoSize, WAVgenerator
return

#If WinActive("ahk_id " . hWAVgenerator)	;hotkeys work only if the window is active, so they do not block typing in other applications
q::F_Triangle()
w::F_Sine()
e::F_Exit()
#If

;==================================================

WAVgeneratorGuiClose(GuiHwnd)
{
	ExitApp, 0
}

;==================================================

F_Exit()
{
	MsgBox, 64, % A_ScriptDir, % A_ScriptName . "`n`n" . "Bye!", 5
	ExitApp, 0
}

;==================================================
;5 tones, 2 s each: 43.2, 86.4, 129.6, 172.8, 216 Hz
F_Triangle()
{
	F_Sweep("tri", 43.2, 43.2)
}

;==================================================
;5 tones, 2 s each, starting from middle C: 261.63, 281.63, ... 341.63 Hz
F_Sine()
{
	F_Sweep("sin", 261.63, 20)
}

;==================================================

F_Sweep(vType, vFreq, vFreqStep)
{
	global vWav
	vPath := A_ScriptDir . "\" . A_Year . A_MM . A_DD . "_" . A_Hour . A_Min . "_WAVgenerator_" . vType . ".wav"

	Critical		;another click or hotkey waits until this file is ready, as all of them share vWav
	F_WavCreate(vWav, 10000)
	Loop, 5
		F_WavTone(vWav, vFreq + (A_Index - 1) * vFreqStep, vType, (A_Index - 1) * 2000, 2000)
	if !F_WavSave(vWav, vPath)
		MsgBox, 16, % A_ScriptName, % "Cannot write file:`n" . vPath
	F_WavPlay(vWav)
}

#Include %A_ScriptDir%\Lib\WAVlib.ahk
