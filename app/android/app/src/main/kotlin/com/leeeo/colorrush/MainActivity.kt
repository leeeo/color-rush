package com.leeeo.colorrush

import com.google.android.play.core.review.ReviewManagerFactory
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.leeeo.colorrush/review")
            .setMethodCallHandler { call, result ->
                if (call.method != "requestReview") {
                    result.notImplemented()
                } else {
                    val manager = ReviewManagerFactory.create(this)
                    manager.requestReviewFlow().addOnCompleteListener { request ->
                        if (request.isSuccessful && !isFinishing && !isDestroyed && hasWindowFocus()) {
                            manager.launchReviewFlow(this, request.result)
                                .addOnCompleteListener { result.success(null) }
                        } else {
                            result.success(null)
                        }
                    }
                }
            }
    }
}
