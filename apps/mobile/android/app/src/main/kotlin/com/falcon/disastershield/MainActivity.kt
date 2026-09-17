package com.falcon.disastershield

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import android.hardware.camera2.CameraManager
import android.media.AudioFormat
import android.media.AudioTrack
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
    private val CHANNEL = "com.falcon.disastershield/falcon_speech"
    private val RECORD_AUDIO_REQUEST_CODE = 4201

    private var methodChannel: MethodChannel? = null
    private var speechRecognizer: SpeechRecognizer? = null
    private var textToSpeech: TextToSpeech? = null
    private var isTtsReady = false

    private var toneGenerator: ToneGenerator? = null
    private var alarmHandler: Handler? = null
    private var isAlarmPlaying = false

    private val alarmRunnable = object : Runnable {
        private var tick = 0
        override fun run() {
            if (!isAlarmPlaying) return
            try {
                if (toneGenerator == null) {
                    toneGenerator = ToneGenerator(AudioManager.STREAM_ALARM, 100)
                }
                // Piercing high-frequency disaster warning beep pattern (audible across open perimeter)
                val tone = when (tick % 4) {
                    0 -> ToneGenerator.TONE_CDMA_HIGH_L
                    1 -> ToneGenerator.TONE_CDMA_EMERGENCY_RINGBACK
                    2 -> ToneGenerator.TONE_CDMA_HIGH_L
                    else -> ToneGenerator.TONE_PROP_BEEP2
                }
                toneGenerator?.startTone(tone, 280)
                tick++
                alarmHandler?.postDelayed(this, 350)
            } catch (e: Exception) {
                // Fail-safe handling for tone generation
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Initialize Android TextToSpeech engine
        textToSpeech = TextToSpeech(this, this)
        alarmHandler = Handler(Looper.getMainLooper())

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "isSupported" -> {
                    val available = SpeechRecognizer.isRecognitionAvailable(this)
                    result.success(available)
                }
                "listen" -> {
                    startListening(result)
                }
                "stopListening" -> {
                    stopListening()
                    result.success(true)
                }
                "speak" -> {
                    val text = call.argument<String>("text") ?: ""
                    speakText(text)
                    result.success(true)
                }
                "playAlarm" -> {
                    playAlarm()
                    result.success(true)
                }
                "stopAlarm" -> {
                    stopAlarm()
                    result.success(true)
                }
                "launchWhatsApp" -> {
                    val phone = call.argument<String>("phone") ?: ""
                    val text = call.argument<String>("text") ?: ""
                    val cleanPhone = phone.replace("+", "").replace(" ", "").replace("-", "").replace("(", "").replace(")", "")
                    try {
                        val encodedText = java.net.URLEncoder.encode(text, "UTF-8")
                        val url = if (cleanPhone.isNotEmpty()) {
                            "https://api.whatsapp.com/send?phone=$cleanPhone&text=$encodedText"
                        } else {
                            "https://api.whatsapp.com/send?text=$encodedText"
                        }
                        val intent = Intent(Intent.ACTION_VIEW)
                        intent.data = android.net.Uri.parse(url)
                        intent.setPackage("com.whatsapp")
                        intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        try {
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            // Fallback to browser or WhatsApp Business if standard WhatsApp is not default
                            val fallbackIntent = Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url))
                            fallbackIntent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            startActivity(fallbackIntent)
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        result.error("WHATSAPP_ERROR", "Could not launch WhatsApp: ${e.message}", null)
                    }
                }
                "launchDialer" -> {
                    val number = call.argument<String>("number") ?: ""
                    try {
                        val intent = Intent(Intent.ACTION_DIAL, android.net.Uri.parse("tel:$number"))
                        intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("DIALER_ERROR", "Could not launch dialer: ${e.message}", null)
                    }
                }
                "setTorch" -> {
                    val enable = call.argument<Boolean>("enable") ?: false
                    setTorch(enable)
                    result.success(true)
                }
                "playK9Whistle" -> {
                    playK9Whistle()
                    result.success(true)
                }
                "stopK9Whistle" -> {
                    stopK9Whistle()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            isTtsReady = true
            textToSpeech?.language = Locale.US
            textToSpeech?.setPitch(1.0f)
            textToSpeech?.setSpeechRate(1.05f)
        }
    }

    private fun startListening(result: MethodChannel.Result) {
        runOnUiThread {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(Manifest.permission.RECORD_AUDIO),
                    RECORD_AUDIO_REQUEST_CODE
                )
                result.error("PERMISSION_DENIED", "Microphone permission is required for Falcon Voice AI", null)
                return@runOnUiThread
            }

            if (!SpeechRecognizer.isRecognitionAvailable(this)) {
                result.error("UNAVAILABLE", "Speech recognition service is not available on this device", null)
                return@runOnUiThread
            }

            try {
                speechRecognizer?.destroy()
                speechRecognizer = SpeechRecognizer.createSpeechRecognizer(this)
                speechRecognizer?.setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) {}
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) {}
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() {}

                    override fun onError(error: Int) {
                        val message = when (error) {
                            SpeechRecognizer.ERROR_AUDIO -> "Audio recording error"
                            SpeechRecognizer.ERROR_CLIENT -> "Client side error"
                            SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Insufficient permissions"
                            SpeechRecognizer.ERROR_NETWORK -> "Network error"
                            SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "Network timeout"
                            SpeechRecognizer.ERROR_NO_MATCH -> "No speech recognized"
                            SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "Recognition service busy"
                            SpeechRecognizer.ERROR_SERVER -> "Server error"
                            SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "No speech input detected"
                            else -> "Recognition error: $error"
                        }
                        methodChannel?.invokeMethod("onSpeechError", message)
                    }

                    override fun onResults(results: Bundle?) {
                        val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        if (!matches.isNullOrEmpty()) {
                            val transcript = matches[0]
                            methodChannel?.invokeMethod("onSpeechResult", transcript)
                        } else {
                            methodChannel?.invokeMethod("onSpeechError", "No speech matches found")
                        }
                    }

                    override fun onPartialResults(partialResults: Bundle?) {
                        val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        if (!matches.isNullOrEmpty()) {
                            methodChannel?.invokeMethod("onPartialResult", matches[0])
                        }
                    }

                    override fun onEvent(eventType: Int, params: Bundle?) {}
                })

                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, Locale.getDefault())
                    putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                }

                speechRecognizer?.startListening(intent)
                result.success(true)
            } catch (e: Exception) {
                result.error("ERROR", "Failed to start listening: ${e.message}", null)
            }
        }
    }

    private fun stopListening() {
        runOnUiThread {
            try {
                speechRecognizer?.stopListening()
            } catch (e: Exception) {
                // Ignore stop error
            }
        }
    }

    private fun speakText(text: String) {
        if (!isTtsReady || textToSpeech == null) {
            textToSpeech = TextToSpeech(this) { status ->
                if (status == TextToSpeech.SUCCESS) {
                    isTtsReady = true
                    textToSpeech?.language = Locale.US
                    textToSpeech?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "falcon_tts_${System.currentTimeMillis()}")
                }
            }
            return
        }
        textToSpeech?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "falcon_tts_${System.currentTimeMillis()}")
    }

    private fun playAlarm() {
        if (isAlarmPlaying) return
        isAlarmPlaying = true
        // Set stream alarm volume to maximum so others in the area clearly hear the disaster warning
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            audioManager?.let { am ->
                val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_ALARM)
                am.setStreamVolume(AudioManager.STREAM_ALARM, maxVol, 0)
            }
        } catch (e: Exception) {}
        alarmHandler?.post(alarmRunnable)
    }

    private fun stopAlarm() {
        isAlarmPlaying = false
        alarmHandler?.removeCallbacks(alarmRunnable)
        try {
            toneGenerator?.stopTone()
            toneGenerator?.release()
            toneGenerator = null
        } catch (e: Exception) {
            // Ignore release error
        }
    }

    private var isK9WhistlePlaying = false
    private var k9AudioTrack: AudioTrack? = null

    private fun setTorch(enable: Boolean) {
        try {
            val cameraManager = getSystemService(Context.CAMERA_SERVICE) as? CameraManager
            val cameraId = cameraManager?.cameraIdList?.firstOrNull()
            if (cameraId != null) {
                cameraManager.setTorchMode(cameraId, enable)
            }
        } catch (e: Exception) {}
    }

    private fun playK9Whistle() {
        if (isK9WhistlePlaying) return
        isK9WhistlePlaying = true
        Thread {
            try {
                val sampleRate = 44100
                val freq = 16000.0 // 16 kHz High-Frequency Search Dog Whistle
                val count = (sampleRate / 2).toInt()
                val samples = ShortArray(count)
                for (i in 0 until count) {
                    val angle = 2.0 * Math.PI * i / (sampleRate / freq)
                    samples[i] = (Math.sin(angle) * Short.MAX_VALUE).toInt().toShort()
                }
                val bufferSize = AudioTrack.getMinBufferSize(
                    sampleRate,
                    AudioFormat.CHANNEL_OUT_MONO,
                    AudioFormat.ENCODING_PCM_16BIT
                )
                k9AudioTrack = AudioTrack(
                    AudioManager.STREAM_ALARM,
                    sampleRate,
                    AudioFormat.CHANNEL_OUT_MONO,
                    AudioFormat.ENCODING_PCM_16BIT,
                    bufferSize.coerceAtLeast(samples.size * 2),
                    AudioTrack.MODE_STREAM
                )
                k9AudioTrack?.play()
                while (isK9WhistlePlaying) {
                    k9AudioTrack?.write(samples, 0, samples.size)
                }
            } catch (e: Exception) {}
        }.start()
    }

    private fun stopK9Whistle() {
        isK9WhistlePlaying = false
        try {
            k9AudioTrack?.stop()
            k9AudioTrack?.release()
            k9AudioTrack = null
        } catch (e: Exception) {}
    }

    override fun onDestroy() {
        stopAlarm()
        try {
            speechRecognizer?.destroy()
            speechRecognizer = null
            textToSpeech?.stop()
            textToSpeech?.shutdown()
            textToSpeech = null
        } catch (e: Exception) {
            // Ignore cleanup error
        }
        super.onDestroy()
    }
}
