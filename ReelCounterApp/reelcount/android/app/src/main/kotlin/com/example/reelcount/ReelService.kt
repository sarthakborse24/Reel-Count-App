package com.example.reelcount

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.graphics.Rect
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class ReelService : AccessibilityService() {
    companion object {
        var connected = false
            private set
    }

    private val prefs by lazy { getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE) }
    private val overlay by lazy { CounterWindow(this) }
    private val handler = Handler(Looper.getMainLooper())
    private val session = FeedSession()
    private val check = Runnable { inspect() }

    override fun onServiceConnected() {
        connected = true
        inspect()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        if (event.eventType == AccessibilityEvent.TYPE_VIEW_SCROLLED ||
            event.eventType == AccessibilityEvent.TYPE_VIEW_SELECTED) {
            val source = event.source
            val kind = event.className.toString()
            val id = source?.viewIdResourceName.orEmpty()
            val pager = kind.contains("ViewPager") || id.contains("pager") ||
                id.endsWith("/reel_recycler") || id.endsWith("/reel_watch_sequence") || id.endsWith("/clips_viewer_view_pager")
            val single = event.fromIndex >= 0 && event.fromIndex == event.toIndex
            val bounds = Rect()
            source?.getBoundsInScreen(bounds)
            val fullList = kind.contains("RecyclerView") && single &&
                bounds.height() > resources.displayMetrics.heightPixels * 0.65
            if (pager || fullList) {
                // Let the page settle before sampling its controls. A swipe emits
                // several scroll events before the new channel label is available.
                pageIndex = if (id.endsWith("/reel_recycler")) -1 else event.fromIndex
                settling = true
                handler.removeCallbacks(update)
                pending = false
                handler.removeCallbacks(settled)
                handler.postDelayed(settled, 350)
                return
            }
        }
        // Coalesce bursts of player updates without postponing the next check indefinitely.
        if (!pending && !settling) {
            pending = true
            handler.postDelayed(update, 150)
        }
    }

    private var pageIndex = -1
    private var settling = false
    private val settled = Runnable {
        settling = false
        inspect(true, pageIndex)
    }
    private var pending = false
    private val update = Runnable { pending = false; inspect() }

    private var creator: Int? = null

    private fun inViewer(root: AccessibilityNodeInfo, instagram: Boolean): Boolean {
        // Some versions omit scroll events. Keep only a transient hash of a
        // visible channel control to recognize a page change in that case.
        creator = null
        var viewer = false
        var remaining = 160
        var selected = false
        var actions = 0
        fun visit(node: AccessibilityNodeInfo, depth: Int): Boolean {
            if (--remaining < 0 || depth > 32) return false
            if (node.isVisibleToUser) {
                val id = node.viewIdResourceName.orEmpty().substringAfterLast('/')
                if (instagram) {
                    if (id.startsWith("clips_viewer_") || id.startsWith("clips_video_") ||
                        id == "clips_swipe_refresh_container") viewer = true
                } else if (id == "reel_watch_fragment_root" || id == "reel_watch_fragment" || id == "reel_watch_sequence" ||
                    id == "shorts_player" || id == "reel_player_page_container" ||
                    id == "reel_player_overlay") viewer = true
                val label = node.contentDescription?.toString()?.lowercase().orEmpty()
                if (creator == null && (label.startsWith("go to channel @") ||
                    (instagram && id == "clips_viewer_user_name"))) {
                    creator = (if (instagram) node.text?.toString() else label)?.hashCode()
                }
                if (viewer && creator != null) return true
                if (node.isSelected && label.substringBefore(',') ==
                    (if (instagram) "reels" else "shorts")) selected = true
                if (label.startsWith("like") || label.startsWith("comment") ||
                    label.startsWith("share")) actions++
            }
            for (i in 0 until node.childCount) {
                if (remaining <= 0) break
                val child = node.getChild(i) ?: continue
                if (visit(child, depth + 1)) return true
            }
            return false
        }
        return visit(root, 0) || viewer || (selected && actions >= 2)
    }

    private fun inspect(scroll: Boolean = false, index: Int = -1) {
        handler.removeCallbacks(check)
        val root = rootInActiveWindow ?: return clear()
        val platform = when (root.packageName?.toString()) {
            "com.instagram.android" -> "instagram"
            "com.google.android.youtube" -> "youtube"
            else -> return clear()
        }
        // A YouTube picture-in-picture window can stay active over the launcher.
        val area = Rect()
        root.getBoundsInScreen(area)
        val screen = resources.displayMetrics
        if (area.width() < screen.widthPixels * 0.70 ||
            area.height() < screen.heightPixels * 0.60) return clear()
        if (settling) return
        val uid = prefs.getString("flutter.firebase_uid", null)
        if ((uid.isNullOrEmpty() && !prefs.getBoolean("flutter.local_mode", false)) ||
            !prefs.getBoolean("flutter.track_" + platform, true) ||
            !inViewer(root, platform == "instagram")) return clear()

        // The event filter excludes other apps. Check for exits even when events stop.
        handler.postDelayed(check, 500)
        val day = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val key = "flutter.stats_" + day
        val stats = JSONObject(prefs.getString(key, null) ?: "{}")
        val limit = prefs.getLong("flutter.daily_limit", 50L).toInt()
        val block = prefs.getBoolean("flutter.block_at_limit", true) && limit > 0
        var total = stats.optInt("total")
        val change = session.observe(platform + day, SystemClock.elapsedRealtime(),
            scroll, index, block && total >= limit, creator)
        if (change.increment) {
            val time = System.currentTimeMillis()
            stats.put("total", ++total).put(platform, stats.optInt(platform) + 1)
                .put("lastSeen", time)
            if (stats.isNull("firstSeen")) stats.put("firstSeen", time)
            if (change.entering) stats.put("sessions", stats.optInt("sessions") + 1)
            val edit = prefs.edit().putString(key, stats.toString())
            if (!uid.isNullOrEmpty()) {
                val queue = "flutter.pending_" + day + "_" + uid
                edit.putLong(queue, prefs.getLong(queue, 0L) + 1)
            }
            edit.apply()
        }
        overlay.show(total, limit, block && total >= limit)
    }

    private fun clear() {
        settling = false
        session.leave()
        handler.removeCallbacksAndMessages(null)
        pending = false
        overlay.hide()
    }

    override fun onInterrupt() = clear()
    override fun onUnbind(intent: Intent): Boolean {
        connected = false
        clear()
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        connected = false
        clear()
        super.onDestroy()
    }
}
