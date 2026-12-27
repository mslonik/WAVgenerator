;	Unit tests. No sound is played. Results go to stdout; exit code = number of failed checks (0 = success).
;	Run in PowerShell from the main folder of the project:
;	& "C:\Program Files\AutoHotkey\AutoHotkey.exe" /ErrorStdOut tests\RunTests.ahk | Out-String

#Requires AutoHotkey v1.1.34+
#SingleInstance, Off
#NoEnv
#Warn
#NoTrayIcon
SetBatchLines, -1
FileEncoding, UTF-8

vPassed := 0, vFailed := 0

T_Header()
T_Sizes()
T_Samples()
T_Pitch()
T_Notes()
T_Files()

FileAppend, % "Passed: " . vPassed . ", failed: " . vFailed . "`n", *
ExitApp, % vFailed

;==================================================
F_Check(vName, vActual, vExpected)
{
	global vPassed, vFailed
	if (vActual = vExpected)
		vPassed++
	else
	{
		vFailed++
		FileAppend, % "FAILED: " . vName . ": expected " . vExpected . ", got " . vActual . "`n", *
	}
}

;==================================================
F_Hex(ByRef vWav, vCount)
{
	local
	vHex := ""
	Loop, % vCount
		vHex .= Format("{:02X}", NumGet(vWav, A_Index - 1, "UChar"))
	return vHex
}

;==================================================
;Frequency measured from the samples: number of periods between the first and the last zero crossing; the final fade out is skipped
F_Measure(ByRef vWav)
{
	local
	vCount := NumGet(vWav, 46, "UInt") - NumGet(vWav, 24, "UInt") // 200, vFirst := "", vLast := 0, vPeriods := 0, vPrev := NumGet(vWav, 58, "Short")
	Loop, % vCount - 1
	{
		vNow := NumGet(vWav, 58 + 2 * A_Index, "Short")
		if (vPrev < 0 and vNow >= 0)
		{
			vLast := A_Index - vNow / (vNow - vPrev)
			if (vFirst = "")
				vFirst := vLast
			else
				vPeriods++
		}
		vPrev := vNow
	}
	return vPeriods * NumGet(vWav, 24, "UInt") / (vLast - vFirst)
}

;==================================================
;Expected header comes from a file created by the original script of 2024
T_Header()
{
	local
	vWav := ""
	F_Check("size of 1 s", F_WavCreate(vWav, 1000), 44158)
	F_Check("header", F_Hex(vWav, 58), "5249464676AC000057415645666D7420120000000100010022560000"
		. "44AC0000020010000000666163740400000022560000" . "6461746144AC0000")
}

;==================================================
T_Sizes()
{
	local
	vWav := ""
	F_Check("fractional number of samples", F_WavCreate(vWav, 1015), 58 + 2 * 22381)
	F_Check("fractional: data size", NumGet(vWav, 54, "UInt"), 2 * 22381)
	F_Check("8 bit: padded size", F_WavCreate(vWav, 1000, 11025, 8), 58 + 11026)
	F_Check("8 bit: data size", NumGet(vWav, 54, "UInt"), 11025)
	F_Check("wrong duration", F_WavCreate(vWav, 0), 0)
	F_Check("wrong bits", F_WavCreate(vWav, 1000, 22050, 24), 0)
}

;==================================================
T_Samples()
{
	local
	vWav := ""
	F_WavCreate(vWav, 1000, 8000)
	F_WavTone(vWav, 1000)
	F_Check("sin 0", NumGet(vWav, 58, "Short"), 0)
	F_Check("sin 90", NumGet(vWav, 62, "Short"), 32767)
	F_Check("sin 270", NumGet(vWav, 70, "Short"), -32767)
	F_Check("sin: last sample", NumGet(vWav, 58 + 2 * 7999, "Short"), 0)
	F_WavTone(vWav, 1000, "tri")
	F_Check("tri 0", NumGet(vWav, 58, "Short"), -32767)
	F_Check("tri 180", NumGet(vWav, 66, "Short"), 32767)
	F_WavCreate(vWav, 1000, 8000, 8)
	F_WavTone(vWav, 1000)
	F_Check("8 bit 0", NumGet(vWav, 58, "UChar"), 128)
	F_Check("8 bit 90", NumGet(vWav, 60, "UChar"), 255)
	F_Check("8 bit 270", NumGet(vWav, 64, "UChar"), 1)
	F_WavCreate(vWav, 1000, 8000)
	F_WavTone(vWav, 1000, "sin", 500, 9999)		;longer than the buffer
	F_Check("nothing before start", NumGet(vWav, 58 + 2 * 3998, "Short"), 0)
	F_Check("tone from start", NumGet(vWav, 58 + 2 * 4002, "Short"), 32767)
	F_Check("header is untouched", NumGet(vWav, 54, "UInt"), 16000)
}

;==================================================
T_Pitch()
{
	local
	vWav := ""
	Loop, Parse, % F_PianoNotes(), |
	{
		F_WavCreate(vWav, 1000)
		F_WavTone(vWav, F_NoteFreq(A_LoopField))
		vCents := 1200 * Log(F_Measure(vWav) / F_NoteFreq(A_LoopField)) / Log(2)
		F_Check("pitch of " . A_LoopField . " within 1 cent (" . vCents . ")", Abs(vCents) < 1, 1)
	}
}

;==================================================
T_Notes()
{
	local
	oNotes := StrSplit(F_PianoNotes(), "|")
	F_Check("number of keys", oNotes.Length(), 88)
	F_Check("key 61", oNotes[61], "61 A5 880.0000")
	F_Check("key 62", oNotes[62], "62 A" . Chr(0x266F) . "5/B" . Chr(0x266D) . "5 932.3275")
	F_Check("name with spaces", F_NoteFreq("64 C6 Soprano C (High C) 1046.502"), "1046.502")
	for vIndex, vNote in oNotes
	{
		F_Check("number of key " . vIndex, StrSplit(vNote, " ")[1], vIndex)
		F_Check("frequency of key " . vIndex, Abs(F_NoteFreq(vNote) / (440 * 2 ** ((vIndex - 49) / 12)) - 1) < 0.00001, 1)
	}
	FileRead, vCsv, % A_ScriptDir . "\..\20240202_Piano.csv"
	F_Check("list is the same as .csv", F_PianoNotes(), Trim(vCsv, "|`r`n"))
}

;==================================================
T_Files()
{
	local
	F_Check("file name", F_WavFileName("Demo", F_NoteFreq("61 A5 880.0000"), 1000), "Demo_880.0000_Hz_1000_ms.wav")
	vWav := "", vPath := A_Temp . "\WAVgenerator_test.wav"
	vSize := F_WavCreate(vWav, 100)
	F_WavTone(vWav, 440)
	F_Check("save", F_WavSave(vWav, vPath), 1)
	F_Check("overwrite", F_WavSave(vWav, vPath), 1)
	FileGetSize, vFileSize, % vPath
	F_Check("size of file", vFileSize, vSize)
	FileDelete, % vPath
	F_Check("save to missing folder", F_WavSave(vWav, A_Temp . "\no such folder\x.wav"), 0)
}

#Include %A_ScriptDir%\..\Lib\WAVlib.ahk
#Include %A_ScriptDir%\..\Lib\PianoNotes.ahk
