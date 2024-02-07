;	Create .wav file which resembles SoundBeep command. Based on work of jeeswg: https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV
;	Ammended by mslonik on 2024-02-04.

#Requires AutoHotkey v1.1.34+ 		; Displays an error and quits if a version requirement is not met.    
#SingleInstance, 		force		; Only one instance of this script may run at a time!
#NoEnv  							; Recommended for performance and compatibility with future AutoHotkey releases.
#Warn  							; Enable warnings to assist with detecting common errors.
ListLines, 			Off			; ListLines is disabled to make it harder to determine how script works.
SetWorkingDir, 		% A_ScriptDir	; Ensures a consistent starting directory.

;==================================================

	vDuration 	:= 2000			;[ms] 
,	vFrequency	:= 261.63			;[Hz] 

F_SoundBeep(vFrequency, vDuration)
ExitApp, 0

;==================================================

F_SoundBeep(vFrequency, vDuration)
{
	F_WAV_Header(vDuration)
	F_SubSin(vFrequency)
	F_SavePlay(vFrequency, vDuration)
}

;==================================================

F_WAV_Header(vDuration)
{
;header is 58 bytes long
;e.g. FOURCC identifiers: RIFF, 'fmt ', data, fact

	global	;assume-global mode of operation

	;settings:
	vQual 			:= "22050,16,1" 	;radio quality: PCM 22.050 kHz, 16 Bit, Mono (Sound Recorder default)
	oTemp 			:= StrSplit(vQual, ",")
	vSamplesPerSec 	:= oTemp.1
	vBitsPerSample 	:= oTemp.2
	vChannels 		:= oTemp.3 		;number of channels (mono or stereo), only mono = 1 is currently supported
	vData			:= 0
	vBytesPerSample 	:= vBitsPerSample / 8
	vSamples 			:= vSamplesPerSec * vDuration / 1000		;samples per channel [s] 
	vSizeData 		:= vChannels * vSamples * vBytesPerSample 	;bytes in sample area; e.g. 1 * 22 050 [samp/s] * 10 [s] * 2 [bytes] = 220 500 [bytes]


	VarSetCapacity(vData, 58 + vSizeData, 0)	;Enlarges a variable's holding capacity; vData is enlarged by 58 bytes (to keep header) and fills it with 0

	StrPut("RIFF", &vData + 0, "CP0") 	;chunkID; copies the string "RIFF" to vData with encoding "CP0" (system default ANSI code page) 
	NumPut(50 + vSizeData, vData, 4) 	;chunkSize; stores a number 50 + vSizeData in vData + offset = 4. 
	StrPut("WAVE", &vData + 8, "CP0") 	;(format)
	StrPut("fmt ", &vData + 12, "CP0") 						;chunkID	;'fmt ' uses a WAVEFORMATEX structure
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
}


;==================================================

F_SubSin(vFreq)
{
	global	;assume-global mode of operation

	local	vAddr 			:= &vData + 58				;beginning of wave data, initial value
		,	vEnd 			:= &vData + 58 + vSizeData	;vSizeData [b], vEnd [b] 
		,	vBatchDuration		:= 2 					;seconds
		,	vBatchSamples		:= vSamplesPerSec * vBatchDuration		;e.g. 22 050 [samples/s] * 2 [s] = 44 100 [samples] 
		,	vSPAddr			:= 0						;Single Period Address
		,	vTemp			:= 0
		,	vPtrSize			:= 0						;in bytes

	if (vBytesPerSample = 1)
		vPtrType := "UChar"
	,	vPtrSize := 1
	else if (vBytesPerSample = 2)
		vPtrType := "Short"
	,	vPtrSize := 2
	else
		return

	vSamplesPerWave := Floor(vSamplesPerSec / vFreq)	;or samples per period; e.g. 22 050 [samples/s] / 261.63 [Hz] = 84 [samples]  
	if (vSamplesPerWave <= 0)
		return
	; vEndWave 		:= vAddr + vBatchSamples * vBytesPerSample	;[b] 
	vSPAddr	 	:= F_SinglePeriod(vSamplesPerWave, vBytesPerSample)		;Single Period Address
	Loop
	{
		if (vAddr + vSamplesPerWave * vBytesPerSample > vEnd)
		; || (vAddr + vSamplesPerWave * vBytesPerSample > vEndWave)
			break
		F_BinaryCopy(vSPAddr, vAddr, vSamplesPerWave, vPtrType, vPtrSize)
		vAddr += vSamplesPerWave * vBytesPerSample
	}
}

;==================================================

F_BinaryCopy(vWhat, vWhere, vHowMany, vPtrType, vPtrSize)
{
	global	;assume-global mode of operation
	local	vTemp := 0

	Loop, % vHowMany
	{
		vTemp := NumGet(vWhat + 0, (A_Index - 1) * vPtrSize, vPtrType)
		NumPut(vTemp, vWhere + 0, (A_Index - 1) * vPtrSize, vPtrType)
	}	
}

;==================================================

F_SavePlay(vFreq, vDur)
{
	global	;assume-global mode of operation

	local	vPath 			:= A_ScriptDir . "\" SubStr(A_ScriptName, 1, -4) . "_" . vFreq . "_" . "Hz" . "_" . vDur . "_" . "ms" . ".wav"
		; ,	vPath 			:= A_ScriptDir . "\" . A_Year . A_MM . A_DD . "_" . A_Hour . A_Min . "_" .  vType . "_" . vFreq . "_" . "Hz" . "_" . vDur . "_" . "ms" . ".wav"

	if !FileExist(vPath)
	{
		oFile := FileOpen(vPath, "w")
		oFile.RawWrite(vData, 58 + vSizeData)
		oFile.Close()
	}
	SoundPlay, % vPath, wait
}

;==================================================
F_SinglePeriod(vSamplesPerWave, vBytesPerSample)
{
	local	pi 			:= 3.141592653589793
		,	vPtrType		:= "" 
		,	vNum1		:= 0
		,	vNum2		:= 0
		,	vAdjustNew	:= 0
		,	vTempNew		:= 0
		,	vNumNew		:= 0
		,	GrantCap		:= 0
		
		vWholePeriod		:= 0		;global variable to store samples of the whole period
	
	GrantCap := VarSetCapacity(vWholePeriod, vSamplesPerWave  * vBytesPerSample, 0)	;Enlarges a variable's holding capacityand filled with 0

	if (vBytesPerSample = 1)
		vPtrType := "UChar", vNum1 := 1, vNum2 := 127
	else if (vBytesPerSample = 2)
		vPtrType := "Short", vNum1 := 0, vNum2 := 32767
	else
		return

	vAdjustNew 	:= (2 * pi)  / vSamplesPerWave 	;size of single step in [rad]; actually I suppose the formula should be (2 * pi)  / (vSamplesPerWave - 1), but then it doesn't sound anymore like original file, it is more harsh
,	vTempNew 		:= 0
	Loop, % vSamplesPerWave
	{
		vNumNew 	:= Round((Sin(vTempNew) + vNum1) * vNum2) 
		NumPut(vNumNew, vWholePeriod, (A_Index - 1) * vBytesPerSample, vPtrType)	;Do not pass a variable reference if the variable contains the target address; in that case, pass an expression such as MyVar + 0
		vTempNew 	+= vAdjustNew
		GrantCap := NumGet(vWholePeriod, (A_Index - 1) * vBytesPerSample, vPtrType)
	}
	return &vWholePeriod
}

/*
Good links:
WAVE File Format
http://web.archive.org/web/200801131952 ... h/wave.htm
Microsoft WAVE soundfile format
http://web.archive.org/web/200812101456 ... aveFormat/
Wave format
https://sharkysoft.com/archive/lava/doc ... ontent.htm
[a 'fmt ' chunk uses a WAVEFORMATEX structure]
WAVEFORMATEX structure (Windows)
https://msdn.microsoft.com/en-us/librar ... s.85).aspx
[use of 'chunkID' and 'chunkSize']
Resource Interchange File Format (RIFF) (Windows)
https://msdn.microsoft.com/en-us/librar ... s.85).aspx

More links:
Wave File Specifications
http://www-mmsp.ece.mcgill.ca/Documents ... /WAVE.html
riff-format.txt
http://www.neurophys.wisc.edu/auditory/riff-format.txt
WAV - Wikipedia
https://en.wikipedia.org/wiki/WAV
*/