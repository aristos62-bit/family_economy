package com.example.family_economy

import android.os.Bundle
import android.util.Log
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // AUD-017: κανένα screenshot / screen recording / στιγμιότυπο «Πρόσφατων».
        try {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } catch (e: Exception) {
            Log.w("FLAG_SECURE", "Could not enable FLAG_SECURE", e)
        }
    }
}
