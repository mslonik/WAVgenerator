;	Create .wav file which resembles SoundBeep command. Based on work of jeeswg: https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV
;	Ammended by mslonik on 2024-02-04.

#Requires AutoHotkey v2.0
#SingleInstance Force		; Only one instance of this script may run at a time!

#Include Lib\WAVlib.ahk

vDuration 	:= 2000			;[ms]
vFrequency	:= 261.63			;[Hz]

F_SoundBeep(vFrequency, vDuration)
ExitApp

;==================================================

F_SoundBeep(vFrequency, vDuration)
{
	oWav := F_WavCreate(vDuration)
	F_WavTone(oWav, vFrequency)
	F_WavSave(oWav, A_ScriptDir . "\" . F_WavFileName(SubStr(A_ScriptName, 1, -4), vFrequency, vDuration))
	F_WavPlay(oWav, true)
}
