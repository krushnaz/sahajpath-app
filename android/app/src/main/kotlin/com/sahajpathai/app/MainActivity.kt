package com.sahajpathai.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.roundToInt

/**
 * Hosts the Flutter app. Adds one platform channel, `sahajpath/tutor_audio`, for the live AI
 * tutor (WebView + WebRTC microphone, which puts Android in voice-call mode):
 *
 * - Output route: a Bluetooth headset if one is connected, else a wired/USB headset, else the
 *   LOUDSPEAKER (never the earpiece). The route is re-applied whenever a headset is connected or
 *   removed mid-session, and reported to Flutter as `routeChanged` ("bluetooth" | "headset" |
 *   "speaker") so the tutor page can tune noise reduction for the microphone in use.
 * - Volume: the volume keys ALWAYS change the MEDIA volume (its slider is shown). Android may play
 *   the tutor's voice on the voice-call stream during the call, so that stream is kept at the same
 *   fraction: at start, on every key press, and after every route change (Android keeps a
 *   separate call volume per output — speaker, Bluetooth — so a new route has its own level). The
 *   call stream cannot reach zero, so media at zero is reported as `volumeChanged` 0 and the
 *   tutor page mutes the voice. The call volume is restored at the end, so phone calls keep
 *   their own volume.
 * - Sessions: start/stop carry a session number. A stop from an earlier tutor session that
 *   arrives late is ignored, so it cannot switch off the next session's routing and volume keys.
 * - Audio focus: other apps (music, videos) pause or duck while the tutor is open.
 * - Bluetooth: routing starts BEFORE the tutor opens the microphone and `startTutorAudio`
 *   answers at once (nothing waits for a headset). A headset can be connected or removed at any
 *   time: the route follows it. If a headset's voice link does not come up within BT_WAIT_MS
 *   (e.g. headphones without a microphone/call profile) the tutor uses the speaker instead.
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null

    /** True while the tutor sheet's audio is active (between start and stop). */
    private var tutorActive = false
    private var previousMode: Int? = null
    private var previousSpeaker: Boolean? = null
    private var previousCallVolume: Int? = null
    private var scoStarted = false
    private var focusRequest: AudioFocusRequest? = null
    private var currentRoute: String? = null

    /** Session number of the tutor sheet that owns the audio now (from startTutorAudio). */
    private var activeSession: Int? = null

    /** Re-aligns the call volume once a new route has settled (the per-device level changes). */
    private val resyncVolume = Runnable { if (tutorActive) syncCallVolume(audio) }

    /** Checks, BT_WAIT_MS after choosing Bluetooth, that the headset's voice link came up. */
    private val bluetoothCheck = Runnable {
        // The headset never opened a voice link: use the speaker rather than nothing.
        if (tutorActive && currentRoute == "bluetooth" && !bluetoothLinkUp(audio)) {
            bluetoothFailed = true
            applyRoute()
        }
    }

    /** Bluetooth could not carry the call this session (until a device is added or removed). */
    private var bluetoothFailed = false

    /** Android 11 and older: the SCO (call audio) link reported connected. */
    private var scoConnected = false
    private var scoReceiverRegistered = false
    private val scoReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            val state = intent.getIntExtra(AudioManager.EXTRA_SCO_AUDIO_STATE, -1)
            when (state) {
                AudioManager.SCO_AUDIO_STATE_CONNECTED -> {
                    scoConnected = true
                    if (tutorActive) syncCallVolume(audio)
                }
                AudioManager.SCO_AUDIO_STATE_DISCONNECTED, AudioManager.SCO_AUDIO_STATE_ERROR -> {
                    val wasConnected = scoConnected
                    scoConnected = false
                    // The headset dropped the link mid-session: re-route (speaker or wired).
                    if (tutorActive && scoStarted && wasConnected) {
                        bluetoothFailed = true
                        applyRoute()
                    }
                }
            }
        }
    }

    /** Android 12+: tells us when the communication device really changed. */
    private var commListener: Any? = null

    private val mainHandler = Handler(Looper.getMainLooper())

    private val deviceCallback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) {
            if (!tutorActive) return
            bluetoothFailed = false
            applyRoute()
        }

        override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) {
            if (!tutorActive) return
            bluetoothFailed = false
            applyRoute()
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sahajpath/tutor_audio")
            .also {
                it.setMethodCallHandler { call, result ->
                    when (call.method) {
                        "startTutorAudio" -> {
                            activeSession = call.argument<Int>("session")
                            startTutorAudio(result)
                        }
                        "stopTutorAudio" -> {
                            val session = call.argument<Int>("session")
                            // A late stop from an earlier session must not end this one.
                            if (session == null || session == activeSession) {
                                stopTutorAudio()
                                activeSession = null
                            }
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                }
            }
        // Payments checkout (Razorpay in a WebView): UPI app links (upi://, intent://, tez://,
        // phonepe://, paytmmp://…) are handed to Android here instead of loading in the WebView.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sahajpath/external_app")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openExternal" -> result.success(openExternal(call.argument<String>("url")))
                    else -> result.notImplemented()
                }
            }
        // Report PDFs: saved into the phone's public Downloads folder (MediaStore on Android 10+).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sahajpath/downloads")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "savePdf" -> {
                        val name = call.argument<String>("name")
                        val bytes = call.argument<ByteArray>("bytes")
                        if (name.isNullOrBlank() || bytes == null) {
                            result.error("BAD_ARGS", "name and bytes are required", null)
                        } else {
                            Thread {
                                val saved = try { savePdfToDownloads(name, bytes) } catch (e: Exception) { null }
                                Handler(Looper.getMainLooper()).post {
                                    if (saved != null) result.success(saved)
                                    else result.error("SAVE_FAILED", "Could not save the file", null)
                                }
                            }.start()
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Opens a payment-app link. `intent://` links are parsed with URI_INTENT_SCHEME and stripped of
     * any explicit component/selector; every intent is BROWSABLE, so only activities that accept
     * links from a browser can be started. Returns false when no app can handle it.
     */
    private fun openExternal(url: String?): Boolean {
        if (url.isNullOrBlank()) return false
        // Payment-app schemes only (same list as checkout_navigation.dart); anything else is refused.
        val scheme = url.substringBefore(':').lowercase()
        if (scheme !in PAYMENT_SCHEMES) return false
        return try {
            val intent = if (url.startsWith("intent:", ignoreCase = true)) {
                Intent.parseUri(url, Intent.URI_INTENT_SCHEME).apply {
                    component = null
                    selector = null
                }
            } else {
                Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url))
            }
            intent.addCategory(Intent.CATEGORY_BROWSABLE)
            startActivity(intent)
            true
        } catch (e: android.content.ActivityNotFoundException) {
            false
        } catch (e: java.net.URISyntaxException) {
            false
        } catch (e: SecurityException) {
            false
        }
    }

    /**
     * Writes a PDF into Downloads. Android 10+: MediaStore (no storage permission). Older: the
     * public Downloads folder (WRITE_EXTERNAL_STORAGE, asked by the app first). A file with the
     * same name gets a "(n)" suffix from Android. Returns "Downloads/<name>".
     */
    private fun savePdfToDownloads(name: String, bytes: ByteArray): String {
        val safe = name.replace(Regex("[^A-Za-z0-9 ._()-]"), "_").take(120)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = contentResolver
            val values = android.content.ContentValues().apply {
                put(android.provider.MediaStore.MediaColumns.DISPLAY_NAME, safe)
                put(android.provider.MediaStore.MediaColumns.MIME_TYPE, "application/pdf")
                put(android.provider.MediaStore.MediaColumns.RELATIVE_PATH, android.os.Environment.DIRECTORY_DOWNLOADS)
                put(android.provider.MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val uri = resolver.insert(android.provider.MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw java.io.IOException("insert failed")
            try {
                resolver.openOutputStream(uri)?.use { it.write(bytes) } ?: throw java.io.IOException("no stream")
                values.clear()
                values.put(android.provider.MediaStore.MediaColumns.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
        } else {
            ("DEPRECATION")
            val dir = android.os.Environment.getExternalStoragePublicDirectory(android.os.Environment.DIRECTORY_DOWNLOADS)
            dir.mkdirs()
            java.io.File(dir, safe).writeBytes(bytes)
        }
        return "Downloads/$safe"
    }

    private val audio: AudioManager
        get() = getSystemService(Context.AUDIO_SERVICE) as AudioManager

    private fun startTutorAudio(result: MethodChannel.Result) {
        val am = audio
        if (!tutorActive) {
            previousMode = am.mode
            @Suppress("DEPRECATION")
            previousSpeaker = am.isSpeakerphoneOn
            previousCallVolume = am.getStreamVolume(AudioManager.STREAM_VOICE_CALL)
            bluetoothFailed = false
            requestFocus(am)
            am.registerAudioDeviceCallback(deviceCallback, mainHandler)
            listenForLinkChanges(am)
        }
        tutorActive = true
        // WebRTC needs communication mode for echo cancellation; keep it, but route it ourselves.
        am.mode = AudioManager.MODE_IN_COMMUNICATION
        applyRoute()
        syncCallVolume(am)
        result.success(currentRoute)
        reportVolume(am)
    }

    private fun bluetoothLinkUp(am: AudioManager): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            am.communicationDevice?.type in BLUETOOTH_TYPES
        } else {
            scoConnected
        }

    private fun listenForLinkChanges(am: AudioManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val listener = AudioManager.OnCommunicationDeviceChangedListener { device ->
                if (device?.type in BLUETOOTH_TYPES) mainHandler.removeCallbacks(bluetoothCheck)
                if (tutorActive) syncCallVolume(audio)
            }
            am.addOnCommunicationDeviceChangedListener(mainExecutor, listener)
            commListener = listener
        } else if (!scoReceiverRegistered) {
            val filter = IntentFilter(AudioManager.ACTION_SCO_AUDIO_STATE_UPDATED)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(scoReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(scoReceiver, filter)
            }
            scoReceiverRegistered = true
        }
    }

    private fun stopListeningForLinkChanges(am: AudioManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (commListener as? AudioManager.OnCommunicationDeviceChangedListener)?.let {
                am.removeOnCommunicationDeviceChangedListener(it)
            }
            commListener = null
        }
        if (scoReceiverRegistered) {
            try {
                unregisterReceiver(scoReceiver)
            } catch (e: IllegalArgumentException) {
                // already gone
            }
            scoReceiverRegistered = false
        }
    }

    private fun stopTutorAudio() {
        if (!tutorActive) return
        tutorActive = false
        mainHandler.removeCallbacks(bluetoothCheck)
        mainHandler.removeCallbacks(resyncVolume)
        val am = audio
        am.unregisterAudioDeviceCallback(deviceCallback)
        stopListeningForLinkChanges(am)
        stopSco(am)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            am.clearCommunicationDevice()
        }
        @Suppress("DEPRECATION")
        am.isSpeakerphoneOn = previousSpeaker ?: false
        previousCallVolume?.let { setCallVolume(am, it) }
        am.mode = previousMode ?: AudioManager.MODE_NORMAL
        abandonFocus(am)
        previousMode = null
        previousSpeaker = null
        previousCallVolume = null
        currentRoute = null
    }

    // ── Output route ──

    private fun applyRoute() {
        val am = audio
        val route = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) routeModern(am) else routeLegacy(am)
        if (route == "bluetooth" && !bluetoothLinkUp(am)) {
            mainHandler.removeCallbacks(bluetoothCheck)
            mainHandler.postDelayed(bluetoothCheck, BT_WAIT_MS)
        }
        if (route != currentRoute) {
            currentRoute = route
            channel?.invokeMethod("routeChanged", route)
            // The new output has its own stored call volume: align it now and once it settles.
            syncCallVolume(am)
            mainHandler.removeCallbacks(resyncVolume)
            mainHandler.postDelayed(resyncVolume, RESYNC_MS)
        }
    }

    /** Android 12+: pick the communication device directly. */
    private fun routeModern(am: AudioManager): String {
        val devices = am.availableCommunicationDevices
        val bluetooth =
            if (bluetoothFailed) null else devices.firstOrNull { it.type in BLUETOOTH_TYPES }
        val wired = devices.firstOrNull { it.type in WIRED_TYPES }
        val speaker = devices.firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER }
        val pick = bluetooth ?: wired ?: speaker
        if (pick != null && am.communicationDevice?.id != pick.id) am.setCommunicationDevice(pick)
        return when {
            pick == null -> "speaker"
            pick === bluetooth -> "bluetooth"
            pick === wired -> "headset"
            else -> "speaker"
        }
    }

    /**
     * Android 11 and older: Bluetooth needs an SCO link; otherwise speakerphone on/off. Many
     * phones list a connected headset only as A2DP (music) until the SCO link is open, so either
     * type counts as "a Bluetooth headset is here".
     */
    @Suppress("DEPRECATION")
    private fun routeLegacy(am: AudioManager): String {
        val outputs = am.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
        val hasBluetooth = !bluetoothFailed && am.isBluetoothScoAvailableOffCall &&
            outputs.any {
                it.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO ||
                    it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
            }
        val hasWired = outputs.any { it.type in WIRED_TYPES }
        return when {
            hasBluetooth -> {
                am.isSpeakerphoneOn = false
                if (!scoStarted) {
                    am.startBluetoothSco()
                    scoStarted = true
                }
                am.isBluetoothScoOn = true
                "bluetooth"
            }
            else -> {
                stopSco(am)
                am.isSpeakerphoneOn = !hasWired
                if (hasWired) "headset" else "speaker"
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun stopSco(am: AudioManager) {
        if (!scoStarted) return
        scoStarted = false
        scoConnected = false
        am.isBluetoothScoOn = false
        am.stopBluetoothSco()
    }

    // ── Volume ──

    /**
     * While the tutor is open, the volume keys always change the MEDIA volume (slider shown) and set
     * the voice-call volume to the same fraction. Elsewhere the keys work as usual.
     */
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        val direction = when (event.keyCode) {
            KeyEvent.KEYCODE_VOLUME_UP -> AudioManager.ADJUST_RAISE
            KeyEvent.KEYCODE_VOLUME_DOWN -> AudioManager.ADJUST_LOWER
            else -> null
        }
        if (!tutorActive || direction == null) return super.dispatchKeyEvent(event)
        if (event.action == KeyEvent.ACTION_DOWN) {
            val am = audio
            am.adjustStreamVolume(AudioManager.STREAM_MUSIC, direction, AudioManager.FLAG_SHOW_UI)
            syncCallVolume(am)
            reportVolume(am)
        }
        return true // consumed (both key down and key up)
    }

    /** Media volume as 0..1, sent to Flutter (the page mutes the voice at 0). */
    private fun reportVolume(am: AudioManager) {
        val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        val fraction = if (max > 0) am.getStreamVolume(AudioManager.STREAM_MUSIC).toDouble() / max else 1.0
        channel?.invokeMethod("volumeChanged", fraction)
    }

    /** Voice-call volume = the media volume's fraction of its range. */
    private fun syncCallVolume(am: AudioManager) {
        val musicMax = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        val fraction = if (musicMax > 0) {
            am.getStreamVolume(AudioManager.STREAM_MUSIC).toFloat() / musicMax
        } else {
            1f
        }
        val callMax = am.getStreamMaxVolume(AudioManager.STREAM_VOICE_CALL)
        val callMin = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            am.getStreamMinVolume(AudioManager.STREAM_VOICE_CALL)
        } else {
            1
        }
        setCallVolume(am, callMin + (fraction * (callMax - callMin)).roundToInt())
    }

    private fun setCallVolume(am: AudioManager, index: Int) {
        val max = am.getStreamMaxVolume(AudioManager.STREAM_VOICE_CALL)
        try {
            am.setStreamVolume(AudioManager.STREAM_VOICE_CALL, index.coerceIn(0, max), 0)
        } catch (e: SecurityException) {
            // Do Not Disturb can block volume changes; the tutor keeps the current volume.
        }
    }

    // ── Audio focus ──

    private fun requestFocus(am: AudioManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build(),
                )
                .setOnAudioFocusChangeListener { }
                .build()
            am.requestAudioFocus(request)
            focusRequest = request
        } else {
            @Suppress("DEPRECATION")
            am.requestAudioFocus(null, AudioManager.STREAM_VOICE_CALL, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
        }
    }

    private fun abandonFocus(am: AudioManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focusRequest?.let { am.abandonAudioFocusRequest(it) }
            focusRequest = null
        } else {
            @Suppress("DEPRECATION")
            am.abandonAudioFocus(null)
        }
    }

    override fun onDestroy() {
        stopTutorAudio()
        super.onDestroy()
    }

    private companion object {
        /** Payment-app link schemes the checkout page may hand to Android (matches checkout_navigation.dart). */
        val PAYMENT_SCHEMES = setOf("upi", "intent", "tez", "gpay", "phonepe", "paytmmp", "paytm", "bhim", "credpay")

        /** How long a Bluetooth headset gets to open its voice link before the speaker is used. */
        const val BT_WAIT_MS = 2500L

        /** When to align the call volume again after a route change (the switch is not instant). */
        const val RESYNC_MS = 600L

        val BLUETOOTH_TYPES: Set<Int> = buildSet {
            add(AudioDeviceInfo.TYPE_BLUETOOTH_SCO)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) add(AudioDeviceInfo.TYPE_BLE_HEADSET)
        }
        val WIRED_TYPES: Set<Int> = buildSet {
            add(AudioDeviceInfo.TYPE_WIRED_HEADSET)
            add(AudioDeviceInfo.TYPE_WIRED_HEADPHONES)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) add(AudioDeviceInfo.TYPE_USB_HEADSET)
        }
    }
}
