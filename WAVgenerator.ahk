;Create .wav files by jeeswg: https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV
ListLines, Off

q:: ;triangular waves
w:: ;sine waves
if InStr(A_ThisHotkey, "q")
	vType := "tri"
else if InStr(A_ThisHotkey, "w")
	vType := "sin"

;settings:
vDir := A_WorkingDir
vPath := vDir . "\" . A_Year . A_MM . A_DD . "_" . A_Hour . A_Min . "_" .  "WAVgenerator" . "_" .  vType . ".wav"
vQual := "22050,16,1" ;radio quality: PCM 22.050 kHz, 16 Bit, Mono (Sound Recorder default)
;vQual := "44100,16,2" ;cd quality: PCM 44.100 kHz, 16 Bit, Stereo
;vQual := "22050,8,1" ;radio quality: PCM 22.050 kHz, 8 Bit, Mono (New Wave Sound)
vDuration := 10 ;seconds

;==================================================

oTemp 			:= StrSplit(vQual, ",")
vSamplesPerSec 	:= oTemp.1
vBitsPerSample 	:= oTemp.2
vChannels 		:= oTemp.3 ;number of channels (mono or stereo)
oTemp 			:= ""

vBytesPerSample 	:= vBitsPerSample / 8
;if vSamples = 1000, mono file will have 1000 samples, stereo file will have 2000 samples (1000 for left speaker, 1000 for right speaker)
vSamples 			:= vSamplesPerSec * vDuration ;samples per channel
vSizeData 		:= vChannels * vSamples * vBytesPerSample ;bytes in sample area; e.g. 1 * 22 050 [samp/s] * 10 [s] * 2 [bytes] = 220 500 [bytes]

if !(vChannels = 1)
{
	MsgBox, % "error: only mono currently supported"
	return
}

;==================================================

;header is 58 bytes
;e.g. FOURCC identifiers: RIFF, 'fmt ', data, fact
VarSetCapacity(vData, 58 + vSizeData, 0)	;Enlarges a variable's holding capacity; vData is enlarged by 58 bytes (to keep header) and fills it with 0

StrPut("RIFF", &vData + 0, "CP0") 	;chunkID; copies the string "RIFF" to vData with encoding "CP0" (system default ANSI code page) 
NumPut(50 + vSizeData, vData, 4) 	;chunkSize; stores a number 50 + vSizeData in vData + offset = 4. 
StrPut("WAVE", &vData + 8, "CP0") 	;(format)

;'fmt ' uses a WAVEFORMATEX structure
StrPut("fmt ", &vData + 12, "CP0") 						;chunkID
NumPut(18, vData, 16) 									;chunkSize ;e.g. 18 for PCM
NumPut(1, vData, 20, "UShort") 							;wFormatTag ;WAVE_FORMAT_PCM := 0x1
NumPut(vChannels, vData, 22, "UShort") 						;nChannels ;1=mono, 2=stereo (number of channels)
NumPut(vSamplesPerSec, vData, 24) 							;nSamplesPerSec ;e.g. 22050
NumPut(vChannels * vSamplesPerSec * vBytesPerSample, vData, 28) 	;nAvgBytesPerSec ;nChannels * nSamplesPerSec * (wBitsPerSample/8)
NumPut(vChannels * vBytesPerSample, vData, 32, "UShort") 		;nBlockAlign ;nChannels * (wBitsPerSample/8)
NumPut(vBitsPerSample, vData, 34, "UShort") 					;wBitsPerSample
NumPut(0, vData, 36, "UShort") 							;cbSize
StrPut("fact", &vData + 38, "CP0") 						;chunkID
NumPut(4, vData, 42) 									;chunkSize
NumPut(vSamples, vData, 46) 								;(number of samples (per channel))

StrPut("data", &vData + 50, "CP0") 						;chunkID
NumPut(vSamples * vChannels * vBytesPerSample, vData, 54) 		;chunkSize ;'NumSamples' * nChannels * (wBitsPerSample/8)

;==================================================

if (vType = "tri")
	Gosub SubTri
else if (vType = "sin")
	Gosub SubSin
return

;==================================================

SubTri:
;diagonal lines:
;e.g. 1: 0, 1, 2, ..., 254, 255, 254, ..., 2, 1
;e.g. 2: 0, 2, 4, ..., 252, 254, 252, ..., 4, 2
;e.g. 4: 0, 4, 8, ..., 248, 252, 248, ..., 8, 4
;e.g. 8: 0, 8, 16, ..., 240, 248, 240, ..., 16, 8

vListNum := "1,2,3,4,5"
if (vBytesPerSample = 1)
	vLimit1 := 0, vLimit2 := 255
else if (vBytesPerSample = 2)
	vLimit1 := -32768, vLimit2 := 32767
Loop, Parse, vListNum, % ","
{
	vIndex2 := A_LoopField
	vList%vIndex2% := vIndex := vLimit1
	vDiff := A_LoopField
	if (vBytesPerSample = 2)
		vDiff *= 256
	Loop
	{
		vIndex += vDiff
		vList%vIndex2% .= "," vIndex
		if (vIndex + vDiff > vLimit2)
			break
	}
	Loop
	{
		vIndex -= vDiff
		vList%vIndex2% .= "," vIndex
		if (vIndex - vDiff <= vLimit1)
			break
	}
}

vAddr := &vData + 58
vEnd := &vData + 58 + vSizeData
vDuration := 2000 ;milliseconds
vSamplesPerDuration := Floor((vSamplesPerSec*vDuration)/1000)
Loop, Parse, vListNum, % ","
{
	vList := vList%A_LoopField%
	StrReplace(vList, ",", "", vSamplesPerWave), vSamplesPerWave += 1
	if (vSamplesPerWave <= 0)
		break
	vEndWave := vAddr + vSamplesPerDuration*vBytesPerSample
	;MsgBox, % vSamplesPerWave
	;MsgBox, % A_Index " " vAddr
	Loop
	{
		if (vAddr + vSamplesPerWave*vBytesPerSample > vEnd)
		|| (vAddr + vSamplesPerWave*vBytesPerSample > vEndWave)
			break
		JEE_WaveWriteList(vAddr, vList, vBytesPerSample)
		vAddr += vSamplesPerWave*vBytesPerSample
	}
}
Gosub SubEnd
return

;==================================================

SubSin:
vAddr 			:= &vData + 58		;beginning of wave data, initial value
vEnd 			:= &vData + 58 + vSizeData	;vSizeData [b], vEnd [b] 
vFreq 			:= 261.63 		;[Hz]; middle C, see https://en.wikipedia.org/wiki/Piano_key_frequencies
vBatchDuration		:= 2 			;seconds
; vDuration 		:= 2000 			;milliseconds
vBatchSamples		:= vSamplesPerSec * vBatchDuration		;e.g. 22 050 [samples/s] * 2 [s] = 44 100 [samples] 
; vSamplesPerDuration := Floor((vSamplesPerSec * vDuration) / 1000)

Loop
{	
	vSamplesPerWave := Floor(vSamplesPerSec / vFreq)	;or samples per period; e.g. 22 050 [samples/s] / 261.63 [Hz] = 84 [samples]  
	if (vSamplesPerWave <= 0)
		break
	vEndWave := vAddr + vBatchSamples * vBytesPerSample	;[b] 
	; vEndWave := vAddr + vSamplesPerDuration * vBytesPerSample
	Loop
	{
		if (vAddr + vSamplesPerWave * vBytesPerSample > vEnd)
		|| (vAddr + vSamplesPerWave * vBytesPerSample > vEndWave)
			break
		JEE_WaveWriteNote(vAddr, vSamplesPerWave, vBytesPerSample)
		vAddr += vSamplesPerWave * vBytesPerSample
	}
	vFreq += 20
}
Gosub SubEnd
return

;==================================================

SubEnd:
if !FileExist(vPath)
{
	oFile := FileOpen(vPath, "w")
	oFile.RawWrite(vData, 58 + vSizeData)
	oFile.Close()

	SoundPlay, % vPath
	; Run, % vPath
	;MsgBox, % "done"
}
return

;==================================================

;e.g. middle C: 261.63 Hz
;we need 261.63 waves per second
;if there are 22050 samples per second
;we need 22050/261.63 = 84.28 samples per wave
;(write sine wave)
JEE_WaveWriteNote(vAddr, vSamplesPerWave, vBytesPerSample)
{
	global	;assume-global mode of operation
	local	pi 			:= 3.141592653589793
	,		OnlySinOld 	:= 0
	,		OnlySinNew 	:= 0

	if (vBytesPerSample = 1)
		vPtrType := "UChar", vNum1 := 1, vNum2 := 127
	else if (vBytesPerSample = 2)
		vPtrType := "Short", vNum1 := 0, vNum2 := 32767
	else
		return
	vAdjustNew 	:= (2 * pi)  / vSamplesPerWave 	;size of single step in [rad]; actually I suppose the formula should be (2 * pi)  / (vSamplesPerWave - 1), but then it doesn't sound anymore like original file, it is more harsh
	; vAdjustOld 		:= 360 / vSamplesPerWave		;size of single step in [°]
	vTempNew 		:= 0
	; vTempOld 		:= 0
	Loop, % vSamplesPerWave
	{
		; OnlySinNew := Sin(vTempNew) + vNum1
		; OnlySinOld := Sin(vTempOld * 0.01745329252) + vNum1
		vNumNew 	:= Round((Sin(vTempNew) + vNum1) * vNum2) 
		; vNumOld := Round((Sin(vTempOld * 0.01745329252) + vNum1) * vNum2) ;pi/180 (approximately 0.01745329252)
		NumPut(vNumNew, vAddr + 0, (A_Index - 1) * vBytesPerSample, vPtrType)
		vTempNew 	+= vAdjustNew
		; vTempOld 	+= vAdjustOld
		; NumPut(vNumOld, vAddr + 0, (A_Index - 1) * vBytesPerSample, vPtrType)
		; OutputDebug, %  "OnlySinOld:" . OnlySinOld . "|" . "OnlySinNew:" . OnlySinNew . "`n"
		; OutputDebug, % "vNumOld:" . vNumOld . "|" . "vNumNew:" . vNumNew . "`n" 
	}
}

;==================================================

JEE_WaveWriteList(vAddr, vList, vBytesPerSample)
{
	if (vBytesPerSample = 1)
		vPtrType := "UChar"
	else if (vBytesPerSample = 2)
		vPtrType := "Short"
	else
		return
	Loop, Parse, vList, % ","
		NumPut(A_LoopField, vAddr+0, (A_Index-1)*vBytesPerSample, vPtrType)
}
