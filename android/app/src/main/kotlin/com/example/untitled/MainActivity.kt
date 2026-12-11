package com.example.untitled

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val ORDER_ALARM_CHANNEL = "com.example.untitled/order_alarm"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ORDER_ALARM_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startAlarm" -> {
                    val orderId = call.argument<String>("orderId")
                    val title = call.argument<String>("title")
                    val body = call.argument<String>("body")
                    OrderAlarmService.startAlarm(applicationContext, orderId, title, body)
                    result.success(true)
                }
                "stopAlarm" -> {
                    OrderAlarmService.stopAlarm(applicationContext)
                    result.success(true)
                }
                "syncPendingOrders" -> {
                    val orderIds = call.argument<List<String>>("orderIds") ?: emptyList()
                    val title = call.argument<String>("title")
                    val body = call.argument<String>("body")
                    OrderAlarmService.syncPendingOrders(applicationContext, orderIds, title, body)
                    result.success(true)
                }
                "isAlarmRunning" -> {
                    result.success(OrderAlarmService.isRinging)
                }
                else -> result.notImplemented()
            }
        }
    }
}