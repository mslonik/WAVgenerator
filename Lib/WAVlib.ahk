;	Shared functions: create, save and play .wav data. No code is executed when this file is included.
;	Based on work of jeeswg: https://www.autohotkey.com/boards/viewtopic.php?f=6&t=34584&hilit=WAV
;	Only mono (1 channel) is supported, 8 or 16 bits per sample.

;==================================================
;Prepares vWav: 58 bytes of header + space for samples. Returns total size in [bytes], 0 in case of wrong parameters.
F_WavCreate(ByRef vWav, vDuration, vSamplesPerSec := 22050, vBitsPerSample := 16)	;vDuration in [ms]
{
	local
	if (vDuration <= 0) or (vSamplesPerSec <= 0) or !(vBitsPerSample = 8 or vBitsPerSample = 16)
		return 0
	F_StopWav()		;the previous content of vWav may still be played from memory
	vBytesPerSample	:= vBitsPerSample // 8
	vSamples			:= Round(vSamplesPerSec * vDuration / 1000)	;always a whole number of samples
	vSizeData			:= vSamples * vBytesPerSample
	vSizeAll			:= 58 + vSizeData + Mod(vSizeData, 2)		;RIFF chunks are padded to even size
	VarSetCapacity(vWav, vSizeAll, 0)

	StrPut("RIFF", &vWav, 4, "CP0")					;chunkID
	NumPut(vSizeAll - 8, vWav, 4, "UInt")				;chunkSize
	StrPut("WAVE", &vWav + 8, 4, "CP0")				;format
	StrPut("fmt ", &vWav + 12, 4, "CP0")				;chunkID; WAVEFORMATEX structure
	NumPut(18, vWav, 16, "UInt")						;chunkSize
	NumPut(1, vWav, 20, "UShort")						;wFormatTag; WAVE_FORMAT_PCM
	NumPut(1, vWav, 22, "UShort")						;nChannels
	NumPut(vSamplesPerSec, vWav, 24, "UInt")			;nSamplesPerSec
	NumPut(vSamplesPerSec * vBytesPerSample, vWav, 28, "UInt")	;nAvgBytesPerSec
	NumPut(vBytesPerSample, vWav, 32, "UShort")			;nBlockAlign
	NumPut(vBitsPerSample, vWav, 34, "UShort")			;wBitsPerSample
	NumPut(0, vWav, 36, "UShort")						;cbSize
	StrPut("fact", &vWav + 38, 4, "CP0")				;chunkID
	NumPut(4, vWav, 42, "UInt")						;chunkSize
	NumPut(vSamples, vWav, 46, "UInt")					;number of samples per channel
	StrPut("data", &vWav + 50, 4, "CP0")				;chunkID
	NumPut(vSizeData, vWav, 54, "UInt")				;chunkSize
	return vSizeAll
}

;==================================================
;Writes one tone into vWav prepared by F_WavCreate. By default the tone fills all the samples.
;Each sample is calculated from the exact frequency; period is not rounded to a whole number of samples, so the pitch is right.
F_WavTone(ByRef vWav, vFreq, vType := "sin", vStartMs := 0, vLengthMs := 0)
{
	local
	vSamplesPerSec	:= NumGet(vWav, 24, "UInt")
	vBits			:= NumGet(vWav, 34, "UShort")
	vSamples		:= NumGet(vWav, 46, "UInt")
	vFirst		:= Round(vSamplesPerSec * vStartMs / 1000)
	vCount		:= vLengthMs ? Round(vSamplesPerSec * vLengthMs / 1000) : vSamples - vFirst
	vCount		:= Min(vCount, vSamples - vFirst)
	vFade		:= Min(vSamplesPerSec // 200, vCount)		;the last 5 ms fade out, otherwise a click is heard at the end
	vStep		:= vFreq / vSamplesPerSec				;part of period per sample
	Loop, % vCount
	{
		vPhase	:= Mod((A_Index - 1) * vStep, 1)
		if (vType = "tri")
			vValue := 1 - 4 * Abs(vPhase - 0.5)			;-1 .. 1 .. -1
		else
			vValue := Sin(vPhase * 6.283185307179586)
		vLeft := vCount - A_Index
		if (vLeft < vFade)
			vValue *= vLeft / vFade
		if (vBits = 8)
			NumPut(Round(128 + vValue * 127), vWav, 57 + vFirst + A_Index, "UChar")
		else
			NumPut(Round(vValue * 32767), vWav, 56 + 2 * (vFirst + A_Index), "Short")
	}
}

;==================================================
;Returns true if the whole file was written. Existing file is overwritten.
F_WavSave(ByRef vWav, vPath)
{
	local
	vSize := NumGet(vWav, 4, "UInt") + 8
	oFile := FileOpen(vPath, "w", "CP0")		;CP0: never add BOM before "RIFF"
	if !IsObject(oFile)
		return false
	vWritten := oFile.RawWrite(vWav, vSize)
	oFile.Close()
	return (vWritten = vSize)
}

;==================================================
;Plays from memory. If vWait is false, vWav must not be changed until F_StopWav is called (F_WavCreate does it).
F_WavPlay(ByRef vWav, vWait := false)
{
	local
	return DllCall("winmm\PlaySoundW", "Ptr", &vWav, "Ptr", 0, "UInt", vWait ? 0x6 : 0x7)	;SND_MEMORY | SND_NODEFAULT (| SND_ASYNC)
}

;==================================================
F_StopWav()
{
	return DllCall("winmm\PlaySoundW", "Ptr", 0, "Ptr", 0, "UInt", 0)
}

;==================================================
F_WavFileName(vPrefix, vFreq, vDuration)
{
	return vPrefix . "_" . vFreq . "_Hz_" . vDuration . "_ms.wav"
}
