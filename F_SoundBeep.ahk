;	Create .wav file which resembles SoundBeep command. Based on work of jeeswg: https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV
;	Ammended by mslonik on 2024-02-04.

#Requires AutoHotkey v1.1.34+ 		; Displays an error and quits if a version requirement is not met.
#SingleInstance, 		force		; Only one instance of this script may run at a time!
#NoEnv  							; Recommended for performance and compatibility with future AutoHotkey releases.
#Warn  							; Enable warnings to assist with detecting common errors.
SetBatchLines, 		-1			; Full speed; otherwise calculation of samples takes several times longer.
SetWorkingDir, 		% A_ScriptDir	; Ensures a consistent starting directory.

vDuration 	:= 2000			;[ms]
vFrequency	:= 261.63			;[Hz]

F_SoundBeep(vFrequency, vDuration)
ExitApp, 0

;==================================================

F_SoundBeep(vFrequency, vDuration)
{
	local
	vWav	:= ""
	vPath	:= A_ScriptDir . "\" . F_WavFileName(SubStr(A_ScriptName, 1, -4), vFrequency, vDuration)
	F_WavCreate(vWav, vDuration)
	F_WavTone(vWav, vFrequency)
	if !F_WavSave(vWav, vPath)
		MsgBox, 16, % A_ScriptName, % "Cannot write file:`n" . vPath
	F_WavPlay(vWav, true)
}

#Include %A_ScriptDir%\Lib\WAVlib.ahk
