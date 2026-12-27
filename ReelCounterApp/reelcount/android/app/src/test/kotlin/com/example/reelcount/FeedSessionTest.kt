package com.example.reelcount

import org.junit.Assert.*
import org.junit.Test

class FeedSessionTest {
    private val session = FeedSession()

    @Test fun firstVideoThenOnePerPage() {
        assertTrue(session.observe("ig", 0, false, -1, false).increment)
        assertFalse(session.observe("ig", 120, true, 0, false).increment)
        assertFalse(session.observe("ig", 800, true, 0, false).increment)
        assertTrue(session.observe("ig", 900, true, 1, false).increment)
        assertFalse(session.observe("ig", 980, true, -1, false).increment)
        assertFalse(session.observe("ig", 2200, false, -1, false).increment)
        assertTrue(session.observe("ig", 2500, true, -1, false).increment)
    }

    @Test fun lateChannelChangeDoesNotDoubleCountSwipe() {
        session.observe("yt", 0, false, -1, false, 12)
        assertTrue(session.observe("yt", 1200, true, -1, false, 12).increment)
        assertFalse(session.observe("yt", 1900, false, -1, false, 14).increment)
        assertTrue(session.observe("yt", 3000, false, -1, false, 15).increment)
    }

    @Test fun blockPersistsAcrossFeedsAndClearsOnNewDay() {
        assertFalse(session.observe("ig1", 0, false, -1, true).increment)
        assertFalse(session.observe("yt1", 800, true, 2, true).increment)
        session.leave()
        assertFalse(session.observe("yt1", 2000, false, -1, true).increment)
        assertTrue(session.observe("yt2", 2100, false, -1, false).increment)
    }
}
