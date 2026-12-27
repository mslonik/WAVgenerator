;	Compare sound of .wav file to SoundBeep command. Based on work of jeeswg: https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV
;	Ammended by mslonik on 2024-02-04.

#Requires AutoHotkey v1.1.34+ 		; Displays an error and quits if a version requirement is not met.
#SingleInstance, 		force		; Only one instance of this script may run at a time!
#NoEnv  							; Recommended for performance and compatibility with future AutoHotkey releases.
#Warn  							; Enable warnings to assist with detecting common errors.
SetBatchLines, 		-1			; Full speed; otherwise calculation of samples takes several times longer.
SetWorkingDir, 		% A_ScriptDir	; Ensures a consistent starting directory.

vWav			:= ""
vNote		:= ""
vNotes		:= StrReplace(F_PianoNotes() . "|", "261.6256|", "261.6256||")	;Middle C is selected by default

Gui, PianoNoteDemo: New, 		-Resize -MaximizeBox -MinimizeBox
Gui, PianoNoteDemo: Add, 		Text,    	, % "Please select piano note:`n`nThe first value is piano key no. left-to-right, next is note code, next is frequency in [Hz]"
Gui, PianoNoteDemo: Add,			DropDownList, 	w200 r20 vvNote, % vNotes
Gui, PianoNoteDemo: Add,			Button,	x+20 Default w150 gF_ButtonGenWave, generate 1 s wav
Gui, PianoNoteDemo: Add,			Button,	y+10	w150 gF_ButtonSoundBeep, SoundBeep 1 s
Gui, PianoNoteDemo: Show, 		Center AutoSize, % SubStr(A_ScriptName, 1, -4)
return

;==================================================

PianoNoteDemoGuiClose(GuiHwnd)
{
	ExitApp, 0
}

;==================================================

F_ButtonSoundBeep()
{
	global vNote
	Gui, PianoNoteDemo: Submit, NoHide
	if (F_NoteFreq(vNote) < 37)
		MsgBox, 48, % A_ScriptName, % "SoundBeep supports frequencies from 37 Hz up."
	else
		SoundBeep, % F_NoteFreq(vNote), 1000
}

;==================================================

F_ButtonGenWave()
{
	global vNote, vWav
	Gui, PianoNoteDemo: Submit, NoHide
	vFreq := F_NoteFreq(vNote)
	vPath := A_ScriptDir . "\" . F_WavFileName(SubStr(A_ScriptName, 1, -4), vFreq, 1000)
	Critical		;another click waits until this file is ready, as both share vWav
	F_WavCreate(vWav, 1000)
	F_WavTone(vWav, vFreq)
	if !F_WavSave(vWav, vPath)
		MsgBox, 16, % A_ScriptName, % "Cannot write file:`n" . vPath
	F_WavPlay(vWav)
}

#Include %A_ScriptDir%\Lib\WAVlib.ahk
#Include %A_ScriptDir%\Lib\PianoNotes.ahk
