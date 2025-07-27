package com.example.story_book

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.pm.PackageManager
import android.content.pm.PackageInfo
import android.util.Base64
import android.util.Log
import java.security.MessageDigest
import java.security.NoSuchAlgorithmException

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.story_book/kakao_hash"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getHashKey") {
                val hashKey = getHashKey()
                if (hashKey != null) {
                    result.success(hashKey)
                } else {
                    result.error("UNAVAILABLE", "Hash key not available.", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun getHashKey(): String? {
        val packageInfo: PackageInfo = try {
            packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNATURES)
        } catch (e: PackageManager.NameNotFoundException) {
            e.printStackTrace()
            return null
        }
        val signatures = packageInfo.signatures
        if (signatures != null) {
            for (signature in signatures) {
                try {
                    val md = MessageDigest.getInstance("SHA")
                    md.update(signature.toByteArray())
                    val hashKey = String(Base64.encode(md.digest(), 0))
                    Log.d("KeyHash:", hashKey)
                    return hashKey
                } catch (e: NoSuchAlgorithmException) {
                    Log.e("KeyHash", "Unable to get MessageDigest.", e)
                }
            }
        }
        return null
    }
}
