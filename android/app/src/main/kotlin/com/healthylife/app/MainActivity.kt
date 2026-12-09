package com.healthylife.app

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The app shows health records: keep them out of the app switcher
        // thumbnail and out of screen recordings.
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
