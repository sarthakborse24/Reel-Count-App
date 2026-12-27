package com.example.reelcount

/** Filters initial page announcements and repeated events from the same swipe. */
class FeedSession {
    private var active = ""
    private var lastCreator: Int? = null
    private var lastCount = 0L
    private var lastIndex = -1

    fun leave() { active = "" }

    fun observe(feed: String, now: Long, scroll: Boolean, index: Int, blocked: Boolean, creator: Int? = null): Change {
        val entering = active != feed
        val changed = creator != null && lastCreator != null && creator != lastCreator
        if (creator != null || entering) lastCreator = creator
        val elapsed = now - lastCount
        val moved = (changed && elapsed >= 950) ||
            (scroll && (index < 0 || index != lastIndex) && elapsed >= 650)
        if (entering) lastIndex = -1
        if (scroll && index >= 0) lastIndex = index
        active = feed
        val increment = !blocked && (entering || moved)
        if (increment) lastCount = now
        return Change(entering, increment)
    }

    data class Change(val entering: Boolean, val increment: Boolean)
}
