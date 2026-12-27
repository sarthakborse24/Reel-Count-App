# Reel Counter

See how many Instagram Reels and YouTube Shorts you watch each day. Set one limit across both feeds and choose whether to block scrolling when you reach it.

[Download the Android test APK](https://github.com/sarthakborse24/Reel-Count-App/releases/download/android-preview-1/ReelCounter.apk) · [Build from source](ReelCounterApp/reelcount/README.md) · [Chrome extension](ReelCounter-main/ReelCounter-main)

## Android

<p>
  <img src="ReelCounterApp/reelcount/Share/dashboard.png" width="290" alt="Today dashboard showing five videos watched and five remaining">
  <img src="ReelCounterApp/reelcount/Share/limit.png" width="290" alt="Daily limit reached screen with a Go home button">
</p>

1. Install the debug APK and choose **Start without an account** for local tracking.
2. Tap **Open Accessibility**, select **Reel Counter** in Android settings, and enable the service.
3. Return to **Today** and look for **Live counter**. Tap **Limit** to choose 5–200 videos per day.
4. Open Instagram Reels or YouTube Shorts. The counter at the top shows your combined total and daily limit. It turns amber at 80% and red at the limit if you keep counting.

**Block at the limit** is on by default. It covers the tracked feed until local midnight. Tap **Go home** to leave. Turn blocking off to keep counting, or use **Settings** to choose which platforms to track. The **+** button records a missed video manually. Scroll down for the seven-day chart.

### Privacy and accuracy

The Android service checks screen controls and scroll events in Instagram and YouTube. It uses a temporary hash of a creator label to help detect video changes. Screen contents stay on the phone. Offline mode stores counts locally. Account mode can send counts to the configured backend for social features. The limit uses the local daily total.

Counts are estimates. Entering a feed counts the first video, and rapid swipes or app layout changes can affect detection. Blocking covers the feed but does not stop audio or picture-in-picture playback. To stop automatic tracking, disable the service in Android Accessibility settings.

### Tested behavior

The Android emulator test used YouTube Shorts. Eight consecutive swipes advanced the counter from 12 to 20. Two further swipes left it at 20, and **Go home** returned to the launcher. Instagram detection, physical devices, and account sync still need verification.

## Chrome extension

Open `chrome://extensions`, enable **Developer mode**, choose **Load unpacked**, and select `ReelCounter-main/ReelCounter-main`. Refresh any open Instagram or YouTube tabs. The extension is separate from the Android accessibility service.
