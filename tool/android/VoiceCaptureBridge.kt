package com.mudabbir.mudabbir_al_asrar

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.media.audiofx.AcousticEchoCanceler
import android.media.audiofx.NoiseSuppressor
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.RandomAccessFile
import kotlin.math.sqrt

/** Local-only 16 kHz mono PCM capture. Audio never leaves app-private cache. */
class VoiceCaptureBridge(private val activity: Activity) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    companion object {
        private const val RATE = 16000
        private const val FRAME = 320
        private const val METHODS = "mudabbir/voice_capture"
        private const val EVENTS = "mudabbir/voice_activity"

        fun register(activity: Activity, messenger: BinaryMessenger) {
            val bridge = VoiceCaptureBridge(activity)
            MethodChannel(messenger, METHODS).setMethodCallHandler(bridge)
            EventChannel(messenger, EVENTS).setStreamHandler(bridge)
        }
    }

    private val lock = Any()
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var running = false
    @Volatile private var sink: EventChannel.EventSink? = null
    private var recorder: AudioRecord? = null
    private var thread: Thread? = null
    private var file: File? = null
    private var bytesWritten = 0L
    private var aec: AcousticEchoCanceler? = null
    private var ns: NoiseSuppressor? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "start" -> result.success(start())
                "stop" -> result.success(stop(false))
                "cancel" -> { stop(true); result.success(true) }
                "capabilities" -> result.success(mapOf(
                    "sample_rate" to RATE,
                    "channels" to 1,
                    "pcm_bits" to 16,
                    "aec_available" to AcousticEchoCanceler.isAvailable(),
                    "noise_suppression_available" to NoiseSuppressor.isAvailable()
                ))
                else -> result.notImplemented()
            }
        } catch (error: Throwable) {
            result.error("VOICE_CAPTURE_FAILED", error.message, null)
        }
    }

    private fun start(): String = synchronized(lock) {
        if (running) return@synchronized file?.absolutePath
            ?: error("Microphone capture is already active.")
        check(ContextCompat.checkSelfPermission(activity, Manifest.permission.RECORD_AUDIO)
            == PackageManager.PERMISSION_GRANTED) { "MICROPHONE_PERMISSION_REQUIRED" }
        val min = AudioRecord.getMinBufferSize(
            RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT
        )
        check(min > 0) { "Unsupported microphone format." }
        val audio = AudioRecord(
            MediaRecorder.AudioSource.VOICE_COMMUNICATION, RATE,
            AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT,
            maxOf(min, FRAME * 2 * 4)
        )
        check(audio.state == AudioRecord.STATE_INITIALIZED) {
            audio.release()
            "Android could not initialize the microphone."
        }
        val target = File(activity.cacheDir, "mudabbir-voice-${System.currentTimeMillis()}.wav")
        target.writeBytes(ByteArray(44))
        file = target
        bytesWritten = 0
        recorder = audio
        aec = if (AcousticEchoCanceler.isAvailable())
            runCatching { AcousticEchoCanceler.create(audio.audioSessionId)?.also { it.enabled = true } }.getOrNull()
        else null
        ns = if (NoiseSuppressor.isAvailable())
            runCatching { NoiseSuppressor.create(audio.audioSessionId)?.also { it.enabled = true } }.getOrNull()
        else null
        audio.startRecording()
        running = true
        thread = Thread({ capture(audio, target) }, "MudabbirVoiceCapture").apply {
            isDaemon = true
            start()
        }
        target.absolutePath
    }

    private fun capture(audio: AudioRecord, target: File) {
        val frame = ShortArray(FRAME)
        var noise = 250.0
        var voiced = 0
        var silent = 0
        var active = false
        target.outputStream().use { output ->
            output.write(ByteArray(44))
            while (running) {
                val count = audio.read(frame, 0, frame.size, AudioRecord.READ_BLOCKING)
                if (count <= 0) break
                val pcm = ByteArray(count * 2)
                var energy = 0.0
                for (i in 0 until count) {
                    val sample = frame[i].toInt()
                    energy += sample.toDouble() * sample
                    pcm[i * 2] = (sample and 0xff).toByte()
                    pcm[i * 2 + 1] = ((sample shr 8) and 0xff).toByte()
                }
                synchronized(lock) {
                    if (!running) break
                    output.write(pcm)
                    bytesWritten += pcm.size
                }
                val rms = sqrt(energy / count)
                val threshold = maxOf(650.0, noise * 2.4)
                if (!active && rms < threshold * 1.4) noise = noise * .94 + rms * .06
                if (rms >= threshold) {
                    voiced++
                    silent = 0
                    if (!active && voiced >= 2) {
                        active = true
                        emit("speech_started", rms)
                    }
                } else {
                    voiced = 0
                    if (active && ++silent >= 20) {
                        active = false
                        silent = 0
                        emit("speech_ended", rms)
                    }
                }
            }
        }
        if (active) emit("speech_ended", 0.0)
    }

    private fun emit(type: String, rms: Double) {
        main.post { sink?.success(mapOf("type" to type, "rms" to rms)) }
    }

    private fun stop(discard: Boolean): String? {
        val activeFile: File?
        val activeThread: Thread?
        synchronized(lock) {
            if (!running && recorder == null) return null
            running = false
            activeFile = file
            activeThread = thread
        }
        runCatching { recorder?.stop() }
        if (activeThread != null && activeThread !== Thread.currentThread()) activeThread.join(1500)
        synchronized(lock) {
            runCatching { aec?.release() }; aec = null
            runCatching { ns?.release() }; ns = null
            runCatching { recorder?.release() }; recorder = null
            thread = null
            file = null
            val captured = bytesWritten
            bytesWritten = 0
            if (activeFile == null) return null
            if (discard || captured == 0L) {
                activeFile.delete()
                return null
            }
            RandomAccessFile(activeFile, "rw").use { writeHeader(it, captured) }
            return activeFile.absolutePath
        }
    }

    private fun writeHeader(out: RandomAccessFile, length: Long) {
        out.seek(0)
        out.writeBytes("RIFF"); intLE(out, length + 36)
        out.writeBytes("WAVEfmt "); intLE(out, 16)
        shortLE(out, 1); shortLE(out, 1); intLE(out, RATE.toLong())
        intLE(out, RATE * 2L); shortLE(out, 2); shortLE(out, 16)
        out.writeBytes("data"); intLE(out, length)
    }
    private fun intLE(out: RandomAccessFile, value: Long) {
        repeat(4) { out.write((value shr (it * 8)).toInt() and 255) }
    }
    private fun shortLE(out: RandomAccessFile, value: Int) {
        out.write(value and 255); out.write((value shr 8) and 255)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { sink = events }
    override fun onCancel(arguments: Any?) { sink = null }
}
