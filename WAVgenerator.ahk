;	Piano keyboard. Compare sound of .wav file to SoundBeep command. Based on work of jeeswg: https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV
;	Ammended by mslonik on 2024-02-04.

#Requires AutoHotkey v2.0
#SingleInstance Force		; Only one instance of this script may run at a time!

#Include Lib\WAVlib.ahk
#Include Lib\PianoNotes.ahk

oNotes		:= F_PianoNotes()
oKeys		:= F_PianoKeys()
oCtrls		:= []			;Text controls of the keyboard; index = piano key no.
vSelected		:= 0				;piano key no.

TraySetIcon(A_ScriptDir . "\Icons\MusicalNote.ico")		;called before the window is created, so the window has the same icon
oGui := Gui("-Resize -MaximizeBox", "WAVgenerator")
oGui.AddText(, "Click a piano key to play it, or select a note from the list.`nThe first value is piano key no. left-to-right, next is note code, next is frequency in [Hz].")
oList := oGui.AddDropDownList("w230 r20", oNotes)
oList.OnEvent("Change", (*) => F_Select(oList.Value))
oGui.AddButton("x+10 yp-1 w150 Default", "Generate 1 s wav").OnEvent("Click", F_ButtonGenWave)
oGui.AddButton("x+10 yp w150", "SoundBeep 1 s").OnEvent("Click", F_ButtonSoundBeep)
F_AddKeyboard()
F_Select(40)					;Middle C
OnMessage(0x200, F_MouseMove)		;WM_MOUSEMOVE
oGui.OnEvent("Close", (*) => ExitApp())
oGui.Show("Center AutoSize")

;==================================================
;Black keys lie on top of white ones: they are created first and all the keys have WS_CLIPSIBLINGS (0x4000000)
F_AddKeyboard()
{
	vWhiteW := 22, vWhiteH := 150, vBlackW := 18, vBlackH := 90
	oList.GetPos(&vX0, &vY0, , &vH)
	vY0 += vH + 15
	oCtrls.Length := oKeys.Length
	for vBlack in [true, false]
	{
		oGui.SetFont(vBlack ? "s7 cWhite" : "s7 cBlack", "Segoe UI")
		for vIndex, oKey in oKeys
		{
			if (oKey.Black != vBlack)
				continue
			if vBlack			;e.g. 62, A♯5, B♭5 one under another
				vPos := "x" . (vX0 + oKey.Whites * vWhiteW - vBlackW // 2) . " y" . vY0 . " w" . vBlackW . " h" . vBlackH
			,	vLabel := "`n`n`n" . StrReplace(StrReplace(oKey.Name, " ", "`n"), "/", "`n")
			else
				vPos := "x" . (vX0 + oKey.Whites * vWhiteW) . " y" . vY0 . " w" . vWhiteW . " h" . vWhiteH
			,	vLabel := "`n`n`n`n`n`n`n`n" . StrReplace(oKey.Name, " ", "`n")
			oCtrl := oGui.AddText(vPos . " Center Border +0x4000000 Background" . F_KeyColor(vIndex), vLabel)
			oCtrl.OnEvent("Click", F_KeyClick.Bind(vIndex))
			oCtrl.OnEvent("DoubleClick", F_KeyClick.Bind(vIndex))		;the second of two fast clicks
			oCtrls[vIndex] := oCtrl
		}
	}
	oGui.SetFont()
}

;==================================================

F_KeyColor(vIndex)
{
	if (vIndex = vSelected)
		return "3399FF"
	return oKeys[vIndex].Black ? "202020" : "FFFFFF"
}

;==================================================
;Selects the key both on the list and on the keyboard
F_Select(vIndex)
{
	global vSelected
	vPrevious	:= vSelected
	vSelected	:= vIndex
	oList.Choose(vIndex)
	for vKey in [vPrevious, vIndex]
		if vKey
		{
			oCtrls[vKey].Opt("Background" . F_KeyColor(vKey))
			oCtrls[vKey].Redraw()
		}
}

;==================================================

F_KeyClick(vIndex, *)
{
	Critical		;the next click waits, so the last one is heard
	F_Select(vIndex)
	oWav := F_WavCreate(1000)
	F_WavTone(oWav, F_NoteFreq(oNotes[vIndex]))
	F_WavPlay(oWav)
}

;==================================================
;Shows full name of the key under the mouse, e.g. "62 A♯5/B♭5"
F_MouseMove(wParam, lParam, vMsg, vHwnd)
{
	static vLast := 0
	if (vHwnd = vLast)
		return
	vLast := vHwnd
	for vIndex, oCtrl in oCtrls
		if (oCtrl.Hwnd = vHwnd)
		{
			ToolTip(oKeys[vIndex].Name)
			SetTimer(F_HideToolTip, 100)
			return
		}
	ToolTip()

	F_HideToolTip()		;no message comes when the mouse leaves the window
	{
		MouseGetPos(, , , &vUnder, 2)
		if (vUnder != vLast)
		{
			ToolTip()
			SetTimer(F_HideToolTip, 0)
			vLast := 0
		}
	}
}

;==================================================

F_ButtonSoundBeep(*)
{
	vFreq := F_NoteFreq(oNotes[vSelected])
	if (vFreq < 37)
		MsgBox("SoundBeep supports frequencies from 37 Hz up.", A_ScriptName, "Icon!")
	else
		SoundBeep(vFreq, 1000)
}

;==================================================

F_ButtonGenWave(*)
{
	vFreq := F_NoteFreq(oNotes[vSelected])
	oWav := F_WavCreate(1000)
	F_WavTone(oWav, vFreq)
	F_WavSave(oWav, A_ScriptDir . "\" . F_NoteFileName(oNotes[vSelected], 1000))
	F_WavPlay(oWav)
}
