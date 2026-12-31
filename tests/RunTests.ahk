;	Unit tests. No sound is played. Results go to stdout; exit code = number of failed checks (0 = success).
;	Run in PowerShell from the main folder of the project:
;	& "C:\Program Files\AutoHotkey\v2\AutoHotkey.exe" /ErrorStdOut tests\RunTests.ahk | Out-String

#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
#Include ..\Lib\WAVlib.ahk
#Include ..\Lib\PianoNotes.ahk
FileEncoding("UTF-8")

vPassed := 0, vFailed := 0

T_Header()
T_Sizes()
T_Samples()
T_Volume()
T_Load()
T_Pitch()
T_Nearest()
T_Notes()
T_Keys()
T_Files()
T_Lists()

FileAppend("Passed: " . vPassed . ", failed: " . vFailed . "`n", "*")
ExitApp(vFailed)

;==================================================
F_Check(vName, vActual, vExpected)
{
	global vPassed, vFailed
	if (vActual == vExpected)
		vPassed++
	else
	{
		vFailed++
		FileAppend("FAILED: " . vName . ": expected " . vExpected . ", got " . vActual . "`n", "*")
	}
}

;==================================================
F_CheckThrows(vName, fFunction, oClass)
{
	vResult := "no error"
	try
		fFunction()
	catch Any as oError
		vResult := Type(oError)
	F_Check(vName, vResult, oClass.Prototype.__Class)
}

;==================================================
F_Hex(oWav, vCount)
{
	vHex := ""
	Loop vCount
		vHex .= Format("{:02X}", NumGet(oWav, A_Index - 1, "UChar"))
	return vHex
}

;==================================================
;Frequency measured from the samples: number of periods between the first and the last zero crossing; the final fade out is skipped
F_Measure(oWav)
{
	vCount := NumGet(oWav, 46, "UInt") - NumGet(oWav, 24, "UInt") // 200
	vFirst := "", vLast := 0, vPeriods := 0, vPrev := NumGet(oWav, 58, "Short")
	Loop vCount - 1
	{
		vNow := NumGet(oWav, 58 + 2 * A_Index, "Short")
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
	return vPeriods * NumGet(oWav, 24, "UInt") / (vLast - vFirst)
}

;==================================================
;Expected header comes from a file created by the original script of 2024
T_Header()
{
	oWav := F_WavCreate(1000)
	F_Check("size of 1 s", oWav.Size, 44158)
	F_Check("header", F_Hex(oWav, 58), "5249464676AC000057415645666D7420120000000100010022560000"
		. "44AC0000020010000000666163740400000022560000" . "6461746144AC0000")
}

;==================================================
T_Sizes()
{
	oWav := F_WavCreate(1015)
	F_Check("fractional number of samples", oWav.Size, 58 + 2 * 22381)
	F_Check("fractional: data size", NumGet(oWav, 54, "UInt"), 2 * 22381)
	oWav := F_WavCreate(1000, 11025, 8)
	F_Check("8 bit: padded size", oWav.Size, 58 + 11026)
	F_Check("8 bit: data size", NumGet(oWav, 54, "UInt"), 11025)
	F_CheckThrows("wrong duration", () => F_WavCreate(0), ValueError)
	F_CheckThrows("wrong bits", () => F_WavCreate(1000, 22050, 24), ValueError)
}

;==================================================
T_Samples()
{
	oWav := F_WavCreate(1000, 8000)
	F_WavTone(oWav, 1000, , , , 1)
	F_Check("sin 0", NumGet(oWav, 58, "Short"), 0)
	F_Check("sin 90", NumGet(oWav, 62, "Short"), 32767)
	F_Check("sin 270", NumGet(oWav, 70, "Short"), -32767)
	F_Check("sin: last sample", NumGet(oWav, 58 + 2 * 7999, "Short"), 0)
	F_WavTone(oWav, 1000, "tri", , , 1)
	F_Check("tri 0", NumGet(oWav, 58, "Short"), -32767)
	F_Check("tri 180", NumGet(oWav, 66, "Short"), 32767)
	F_WavTone(oWav, 1000, "sqr", , , 1)
	F_Check("square: first half", NumGet(oWav, 58, "Short") . " " . NumGet(oWav, 64, "Short"), "32767 32767")
	F_Check("square: second half", NumGet(oWav, 66, "Short") . " " . NumGet(oWav, 72, "Short"), "-32767 -32767")
	F_CheckThrows("unknown wave", () => F_WavTone(oWav, 1000, "saw"), ValueError)
	oWav := F_WavCreate(1000, 8000, 8)
	F_WavTone(oWav, 1000, , , , 1)
	F_Check("8 bit 0", NumGet(oWav, 58, "UChar"), 128)
	F_Check("8 bit 90", NumGet(oWav, 60, "UChar"), 255)
	F_Check("8 bit 270", NumGet(oWav, 64, "UChar"), 1)
	oWav := F_WavCreate(1000, 8000)
	F_WavTone(oWav, 1000, "sin", 500, 9999, 1)		;longer than the buffer
	F_Check("nothing before start", NumGet(oWav, 58 + 2 * 3998, "Short"), 0)
	F_Check("tone from start", NumGet(oWav, 58 + 2 * 4002, "Short"), 32767)
	F_Check("header is untouched", NumGet(oWav, 54, "UInt"), 16000)
}

;==================================================
T_Volume()
{
	oWav := F_WavCreate(1000, 8000)
	F_WavTone(oWav, 1000)
	F_Check("default volume is one half, as SoundBeep", NumGet(oWav, 62, "Short") . " " . NumGet(oWav, 70, "Short"), "16384 -16384")
	F_WavTone(oWav, 1000, "sqr", , , 0.25)
	F_Check("volume 0.25", NumGet(oWav, 58, "Short"), 8192)
	F_CheckThrows("too loud", () => F_WavTone(oWav, 1000, , , , 1.5), ValueError)
}

;==================================================
T_Load()
{
	vPath := A_Temp . "\WAVgenerator_test_load.wav"
	oWav := F_WavCreate(300)
	F_WavTone(oWav, 440)
	F_WavSave(oWav, vPath)
	oRead := F_WavLoad(vPath)
	F_Check("loaded file is the same", IsObject(oRead) ? (oRead.Size = oWav.Size) . DllCall("msvcrt\memcmp", "Ptr", oRead, "Ptr", oWav, "Ptr", oWav.Size, "Cdecl Int") : "", "10")
	oFile := FileOpen(vPath, "w")
	oFile.RawWrite(oWav, 1000)
	oFile.Close()
	F_Check("damaged file is refused", F_WavLoad(vPath), "")
	oFile := FileOpen(vPath, "w")
	oFile.Write("This is not a sound, but its size is large enough to contain a header.")
	oFile.Close()
	F_Check("other file is refused", F_WavLoad(vPath), "")
	FileDelete(vPath)
	F_Check("missing file", F_WavLoad(vPath), "")
}

;==================================================
T_Nearest()
{
	for vPair in [[400, 47], [500, 51], [600, 54], [440, 49], [27, 1], [1, 1], [32767, 88], [4186.009, 88], [452, 49], [454, 50]]		;the border between A4 and A♯4 is 452.9 Hz
		F_Check("nearest key of " . vPair[1] . " Hz", F_KeyNearest(vPair[1]), vPair[2])
	F_Check("wrong frequency", F_KeyNearest("x") . F_KeyNearest(0), "00")
	for vIndex, vNote in F_PianoNotes()
		if (F_KeyNearest(F_NoteFreq(vNote)) != vIndex)
			F_Check("nearest key of " . vNote, F_KeyNearest(F_NoteFreq(vNote)), vIndex)
}

;==================================================
T_Pitch()
{
	for vNote in F_PianoNotes()
	{
		oWav := F_WavCreate(1000)
		F_WavTone(oWav, F_NoteFreq(vNote))
		vCents := 1200 * Log(F_Measure(oWav) / F_NoteFreq(vNote)) / Log(2)
		F_Check("pitch of " . vNote . " within 1 cent (" . vCents . ")", Abs(vCents) < 1, true)
	}
}

;==================================================
T_Notes()
{
	oNotes := F_PianoNotes()
	F_Check("number of keys", oNotes.Length, 88)
	F_Check("key 61", oNotes[61], "61 A5 880.0000")
	F_Check("key 62", oNotes[62], "62 A" . Chr(0x266F) . "5/B" . Chr(0x266D) . "5 932.3275")
	F_Check("name with spaces", F_NoteFreq("64 C6 Soprano C (High C) 1046.502"), "1046.502")
	vJoined := ""
	for vIndex, vNote in oNotes
	{
		vJoined .= vNote . "|"
		F_Check("number of key " . vIndex, Integer(StrSplit(vNote, " ")[1]), vIndex)
		F_Check("frequency of key " . vIndex, Abs(F_NoteFreq(vNote) / (440 * 2 ** ((vIndex - 49) / 12)) - 1) < 0.00001, true)
	}
	F_Check("list is the same as .csv", vJoined, Trim(FileRead(A_ScriptDir . "\..\20240202_Piano.csv"), "`r`n"))
}

;==================================================
T_Keys()
{
	oKeys := F_PianoKeys()
	vBlacks := 0
	for vIndex, oKey in oKeys
	{
		vBlacks += oKey.Black
		F_Check("name of key " . vIndex . " is on the list", InStr(F_PianoNotes()[vIndex], oKey.Name . " "), 1)
		F_Check("color of key " . vIndex, oKey.Black, InStr(" 2 5 7 10 0 ", " " . Mod(vIndex, 12) . " ") > 0)
	}
	F_Check("number of black keys", vBlacks, 36)
	F_Check("number of white keys", oKeys[88].Whites + 1, 52)
	F_Check("name of key 61", oKeys[61].Name, "61 A5")
	F_Check("name of key 40", oKeys[40].Name, "40 C4")
}

;==================================================
T_Files()
{
	F_Check("file name", F_WavFileName("Demo", F_NoteFreq("61 A5 880.0000"), 1000), "Demo_880.0000_Hz_1000_ms.wav")
	F_Check("note file name", F_NoteFileName("61 A5 880.0000", 1000), "61_A5_880_0000_Hz_1000_ms.wav")
	F_Check("note file name: black key", F_NoteFileName("62 A♯5/B♭5 932.3275", 1000), "62_A♯5-B♭5_932_3275_Hz_1000_ms.wav")
	F_Check("note file name: description is skipped", F_NoteFileName("40 C4 Middle C 261.6256", 1000), "40_C4_261_6256_Hz_1000_ms.wav")
	for vNote in F_PianoNotes()
		F_Check("no forbidden characters: " . vNote, RegExMatch(F_NoteFileName(vNote, 1000), '[\\/:*?"<>|\s]'), 0)
	vPath := A_Temp . "\WAVgenerator_test_" . ProcessExist() . ".wav"
	oWav := F_WavCreate(100)
	F_WavTone(oWav, 440)
	F_WavSave(oWav, vPath)
	F_WavSave(oWav, vPath)
	F_Check("size of overwritten file", FileGetSize(vPath), oWav.Size)
	F_Check("content of file", F_Hex(FileRead(vPath, "RAW"), 200), F_Hex(oWav, 200))
	FileDelete(vPath)
	F_CheckThrows("save to missing folder", () => F_WavSave(oWav, A_Temp . "\no such folder\x.wav"), OSError)
}

;==================================================
T_Lists()
{
	oFreq := F_Range(20, 20000)
	F_Check("frequencies: count", oFreq.Length, 19981)
	F_Check("frequencies: first and last", oFreq[1] . " " . oFreq[19981], "20 20000")
	oTime := F_Range(1, 100, 10, "{:.1f}")
	F_Check("times: count", oTime.Length, 100)
	F_Check("times: first, default, last", oTime[1] . " " . oTime[10] . " " . oTime[100], "0.1 1.0 10.0")
	for vText, vExpected in Map("20", "20", "20000", "20000", "19.99", "", "20000.5", "", " 440,5 ", "440.5", "abc", "", "", "", "-50", "", "1e3", "", "0x100", "")
		F_Check("typed frequency '" . vText . "'", F_ParseFreq(vText), vExpected)
	for vIndex, vNote in F_PianoNotes()
		F_Check("key by frequency " . vNote, F_KeyByFreq(F_ParseFreq(F_NoteFreq(vNote))), vIndex)
	F_Check("key by typed 880", F_KeyByFreq(F_ParseFreq("880")), 61)
	F_Check("key by typed 27,5", F_KeyByFreq(F_ParseFreq("27,5")), 1)
	F_Check("no key for 262", F_KeyByFreq(262), 0)
	F_Check("no key for wrong text", F_KeyByFreq(""), 0)
	F_Check("file name without key", F_FreqFileName("440.5", 2500), "440_5_Hz_2500_ms.wav")
	for vFreq in [20, 5000, 10000, 10001, 15000, 20000]
	{
		oWav := F_WavCreate(1000, F_SamplesPerSec(vFreq))
		F_WavTone(oWav, vFreq)
		F_Check("pitch of " . vFreq . " Hz", Abs(1200 * Log(F_Measure(oWav) / vFreq) / Log(2)) < 1, true)
	}
	for vType in ["tri", "sqr"]
		for vFreq in [20, 261.6256, 4186.009, 20000]
		{
			oWav := F_WavCreate(1000, F_SamplesPerSec(vFreq, vType))
			F_WavTone(oWav, vFreq, vType)
			F_Check("pitch of " . vType . " " . vFreq . " Hz", Abs(1200 * Log(F_Measure(oWav) / vFreq) / Log(2)) < 1, true)
		}
	F_Check("file name with wave", F_NoteFileName("61 A5 880.0000", 1000, "square"), "61_A5_880_0000_Hz_1000_ms_square.wav")
	F_CheckThrows("sampling rate too low", () => F_WavTone(F_WavCreate(100), 20000), ValueError)
}
