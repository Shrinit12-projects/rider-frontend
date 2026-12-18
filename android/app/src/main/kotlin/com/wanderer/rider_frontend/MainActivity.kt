package com.wanderer.rider_frontend

import android.content.Intent
import android.location.Geocoder
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val shareChannelName = "com.wanderer/location_share"
    private val geocoderExecutor = Executors.newSingleThreadExecutor()
    private var shareChannel: MethodChannel? = null
    private var pendingSharedText: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        shareChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, shareChannelName)
        shareChannel?.setMethodCallHandler { call, result ->
            if (call.method == "getInitialSharedText") {
                result.success(pendingSharedText)
                pendingSharedText = null
            } else if (call.method == "clearSharedText") {
                pendingSharedText = null
                result.success(null)
            } else if (call.method == "searchAddress") {
                val query = call.argument<String>("query")?.trim()
                if (query.isNullOrEmpty()) {
                    result.success(emptyList<Map<String, Any>>())
                } else {
                    geocoderExecutor.execute {
                        try {
                            @Suppress("DEPRECATION")
                            val addresses = Geocoder(this, Locale.getDefault())
                                .getFromLocationName(query, 5)
                                .orEmpty()
                            val matches = addresses.map { address ->
                                mapOf(
                                    "name" to (address.getAddressLine(0) ?: query),
                                    "latitude" to address.latitude,
                                    "longitude" to address.longitude,
                                )
                            }
                            runOnUiThread { result.success(matches) }
                        } catch (error: Exception) {
                            runOnUiThread { result.error("GEOCODER_ERROR", error.message, null) }
                        }
                    }
                }
            } else if (call.method == "reverseGeocode") {
                val latitude = call.argument<Double>("latitude")
                val longitude = call.argument<Double>("longitude")
                if (latitude == null || longitude == null) {
                    result.error("INVALID_COORDINATES", "Latitude and longitude are required", null)
                } else {
                    geocoderExecutor.execute {
                        try {
                            @Suppress("DEPRECATION")
                            val address = Geocoder(this, Locale.getDefault())
                                .getFromLocation(latitude, longitude, 1)
                                ?.firstOrNull()?.getAddressLine(0)
                            runOnUiThread { result.success(address) }
                        } catch (error: Exception) {
                            runOnUiThread { result.success(null) }
                        }
                    }
                }
            } else if (call.method == "shareLocation") {
                val text = call.argument<String>("text")
                if (text.isNullOrBlank()) {
                    result.error("EMPTY_LOCATION", "Location text is required", null)
                } else {
                    val sendIntent = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_TEXT, text)
                    }
                    startActivity(Intent.createChooser(sendIntent, "Share destination"))
                    result.success(null)
                }
            } else {
                result.notImplemented()
            }
        }
        pendingSharedText = pendingSharedText ?: sharedTextFrom(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val sharedText = sharedTextFrom(intent) ?: return
        pendingSharedText = sharedText
        val channel = shareChannel
        if (channel == null) {
            pendingSharedText = sharedText
        } else {
            channel.invokeMethod("sharedText", sharedText)
        }
    }

    private fun sharedTextFrom(intent: Intent?): String? {
        if (intent == null) return null
        val shared = when (intent.action) {
            Intent.ACTION_SEND -> intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
            Intent.ACTION_VIEW -> intent.data?.toString()
            else -> null
        }
        return shared?.takeIf { it.isNotBlank() }
            ?: intent.clipData?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.text?.toString()
    }
}
