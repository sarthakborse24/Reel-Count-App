package com.example.reelcount

import android.accessibilityservice.AccessibilityService
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

class CounterWindow(private val service: AccessibilityService) {
    private val windows = service.getSystemService(WindowManager::class.java)
    private var view: View? = null
    private var shown = ""
    private fun dp(n: Int) = (n * service.resources.displayMetrics.density).toInt()
    private fun label(value: String, size: Float, color: Int) = TextView(service).apply {
        text = value
        textSize = size
        gravity = Gravity.CENTER
        setTextColor(color)
        setPadding(dp(16), dp(8), dp(16), dp(8))
    }

    fun show(total: Int, limit: Int, blocked: Boolean) {
        val key = "$total/$limit/$blocked"
        if (shown == key) return
        hide()
        val mint = Color.rgb(132, 240, 201)
        val ink = Color.rgb(13, 20, 29)
        val accent = when {
            total >= limit -> Color.rgb(255, 145, 134)
            total >= limit * 0.8 -> Color.rgb(255, 204, 118)
            else -> mint
        }
        val panel = if (blocked) LinearLayout(service).apply {
            setPadding(dp(24), 0, dp(24), 0)
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(ink)
            isClickable = true
            addView(label("DAILY LIMIT REACHED", 13f, mint))
            addView(label("$total watched today", 26f, Color.WHITE))
            addView(label("Reels and Shorts are paused until midnight.", 16f, Color.LTGRAY))
            addView(Button(service).apply {
                text = "Go home"
                isAllCaps = false
                setTextColor(ink)
                backgroundTintList = android.content.res.ColorStateList.valueOf(mint)
                setPadding(dp(36), dp(12), dp(36), dp(12))
                setOnClickListener { service.performGlobalAction(AccessibilityService.GLOBAL_ACTION_HOME) }
            })
            addView(label("Change your limit in Reel Counter", 13f, Color.LTGRAY))
        } else label("Today   $total / $limit", 15f, accent).apply {
            paint.isFakeBoldText = true
            background = GradientDrawable().apply {
                setColor(ink)
                cornerRadius = dp(28).toFloat()
                setStroke(dp(1), accent)
            }
        }
        val size = if (blocked) -1 else -2
        val params = WindowManager.LayoutParams(size, size,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                (if (blocked) 0 else WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE),
            PixelFormat.TRANSLUCENT).apply {
                gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
                y = if (blocked) 0 else dp(32)
            }
        windows.addView(panel, params)
        view = panel
        shown = key
    }

    fun hide() {
        view?.let { windows.removeViewImmediate(it) }
        view = null
        shown = ""
    }
}
