;	Piano keyboard. Play a tone or save it as .wav file. Based on work of jeeswg: https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV
;	Ammended by mslonik on 2024-02-04.

#Requires AutoHotkey v2.0
#SingleInstance Force		; Only one instance of this script may run at a time!

#Include Lib\WAVlib.ahk
#Include Lib\PianoNotes.ahk

oNotes		:= F_PianoNotes()
oKeys		:= F_PianoKeys()
oCtrls		:= []			;Text controls of the keyboard; index = piano key no.
oTips		:= Map()			;Hwnd of a control -> its tooltip
vSelected		:= 0				;piano key no.; 0 if the frequency does not belong to any key

TraySetIcon(A_ScriptDir . "\Icons\MusicalNote.ico")		;called before the window is created, so the window has the same icon
oGui := Gui("-Resize -MaximizeBox", "WAVgenerator")
oGui.AddText(, "Click a piano key to play it, or select a note from the list. You can also select or type any frequency from 20 to 20 000 Hz.`nThe first value is piano key no. left-to-right, next is note code, next is frequency in [Hz].")
oList := oGui.AddDropDownList("w230 r20", oNotes)
oList.OnEvent("Change", (*) => F_Select(oList.Value))
oSave := oGui.AddButton("x+10 yp-1 w150 Default")
oSave.OnEvent("Click", F_ButtonSave)
oGui.SetFont("s12", "Segoe UI Symbol")
oInfo := oGui.AddText("x+4 yp w20 Center", Chr(0x24D8))		;letter i in a circle
oGui.SetFont()
oTips[oInfo.Hwnd] := "Files are saved in the same folder as this script:`n" . A_ScriptDir
oInfo.OnEvent("Click", (*) => F_ShowTip(oInfo.Hwnd))
oSound := oGui.AddButton("x+6 yp w150")
oSound.OnEvent("Click", F_ButtonSound)
oGui.AddText("x+20 yp+5", "Frequency [Hz]:")
oFreq := oGui.AddComboBox("x+5 yp-4 w90 r20")
SendMessage(0xB, 0, 0, oFreq)			;WM_SETREDRAW off: without it, adding of almost 20 000 items takes more than 1 s
oFreq.Add(F_Range(20, 20000))
SendMessage(0xB, 1, 0, oFreq)
oFreq.OnEvent("Change", (*) => F_ShowKey(F_KeyByFreq(F_ParseFreq(oFreq.Text))))
oFreq.OnCommand(7, (*) => SetTimer(F_PreselectFreq, -1))		;CBN_DROPDOWN; timer, because Windows clears the selection just after this message
oGui.AddText("x+20 yp+4", "Time [s]:")
oTime := oGui.AddDropDownList("x+5 yp-4 w60 r20 Choose10", F_Range(1, 100, 10, "{:.1f}"))		;0.1 ... 10.0
oTime.OnEvent("Change", F_ShowTime)
oGui.AddText("x+20 yp+4", "Wave:")
oWave := oGui.AddDropDownList("x+5 yp-4 w80 Choose1", ["sine", "triangle", "square"])
F_ShowTime()
F_AddKeyboard()
oStatus := oGui.AddText("xm y+10 w1144 +0x80")		;SS_NOPREFIX: show "&" in a path as it is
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
			oTips[oCtrl.Hwnd] := oKey.Name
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
;Selects the key and its exact frequency
F_Select(vIndex)
{
	F_ShowKey(vIndex)
	ControlSetText(F_NoteFreq(oNotes[vIndex]), oFreq)
}

;==================================================
;Shows the key both on the list and on the keyboard; 0 = no key
F_ShowKey(vIndex)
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
;Selects the nearest integer on the dropped down list of frequencies, e.g. 262 for 261.6256.
;The exact frequency stays in the edit field, unless user clicks an item of the list.
F_PreselectFreq()
{
	vFreq := F_ParseFreq(oFreq.Text)
	if (vFreq = "")
		return
	oInfoCB := Buffer(40 + 3 * A_PtrSize, 0)			;COMBOBOXINFO
	NumPut("UInt", oInfoCB.Size, oInfoCB)
	DllCall("GetComboBoxInfo", "Ptr", oFreq.Hwnd, "Ptr", oInfoCB)
	vHwndList := NumGet(oInfoCB, 40 + 2 * A_PtrSize, "Ptr")
	vItem := Round(vFreq) - 20						;the first item, 20 Hz, has number 0
	SendMessage(0x197, Max(0, vItem - 9), 0, vHwndList)	;LB_SETTOPINDEX: selected item in the middle
	SendMessage(0x186, vItem, 0, vHwndList)				;LB_SETCURSEL
}

;==================================================
;Shows the selected time on the buttons, e.g. "Sound for 1 s"
F_ShowTime(*)
{
	vTime := Format("{:g}", oTime.Text)
	oSave.Text	:= "Save " . vTime . " s wav"
	oSound.Text	:= "Sound for " . vTime . " s"
}

;==================================================

F_KeyClick(vIndex, *)
{
	Critical		;the next click waits, so the last one is heard
	F_Select(vIndex)
	F_ButtonSound()
}

;==================================================
;Returns the selected tone, or "" if the typed frequency is wrong
F_CreateTone()
{
	vFreq := F_ParseFreq(oFreq.Text)
	if (vFreq = "")
	{
		MsgBox("Frequency must be a number from 20 to 20000 Hz.", A_ScriptName, "Icon!")
		return ""
	}
	vType := ["sin", "tri", "sqr"][oWave.Value]
	oWav := F_WavCreate(F_Duration(), F_SamplesPerSec(vFreq, vType))
	F_WavTone(oWav, vFreq, vType)
	return oWav
}

;==================================================
;Selected time in [ms]
F_Duration()
{
	return Round(oTime.Text * 1000)
}

;==================================================

F_ButtonSound(*)
{
	Critical
	if (oWav := F_CreateTone())
		F_WavPlay(oWav)
}

;==================================================

F_ButtonSave(*)
{
	Critical
	if !(oWav := F_CreateTone())
		return
	vName := vSelected ? F_NoteFileName(oNotes[vSelected], F_Duration(), oWave.Text) : F_FreqFileName(F_ParseFreq(oFreq.Text), F_Duration(), oWave.Text)
	F_WavSave(oWav, A_ScriptDir . "\" . vName)
	oStatus.Text := FormatTime(, "HH:mm:ss") . "  Saved: " . A_ScriptDir . "\" . vName
}

;==================================================
;Shows tooltip of the control under the mouse, e.g. full name of a piano key
F_MouseMove(wParam, lParam, vMsg, vHwnd)
{
	static vLast := 0
	if (vHwnd = vLast)
		return
	vLast := vHwnd
	if oTips.Has(vHwnd)
		F_ShowTip(vHwnd)
	else
		ToolTip()
	SetTimer(F_CheckMouse, 100)

	F_CheckMouse()		;no message comes when the mouse leaves the window
	{
		MouseGetPos(, , , &vUnder, 2)
		if (vUnder != vLast)
		{
			ToolTip()
			SetTimer(F_CheckMouse, 0)
			vLast := 0
		}
	}
}

;==================================================

F_ShowTip(vHwnd)
{
	ToolTip(oTips[vHwnd])
}
