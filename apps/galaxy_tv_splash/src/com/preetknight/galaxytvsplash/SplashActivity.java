package com.preetknight.galaxytvsplash;

import android.app.Activity;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.hardware.display.DisplayManager;
import android.media.AudioAttributes;
import android.media.AudioDeviceInfo;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.util.Log;
import android.view.Display;
import android.view.KeyEvent;
import android.view.View;
import android.view.WindowManager;

public class SplashActivity extends Activity implements GalaxyTvSplashView.Listener, Runnable {

    private static final String TAG = "GalaxyTvSplash";
    private static final long HDMI_STABLE_MS   = 2800L; // Wait 2.8s after BOTH HDMI display + HDMI audio stabilize (LG OLED HDCP/4K lock)
    private static final long NO_HDMI_GIVEUP_MS = 22000L; // If booted unplugged (no TV), open Glass Launcher after 22s

    private final Handler handler = new Handler(Looper.getMainLooper());
    private GalaxyTvSplashView splashView;
    private MediaPlayer mediaPlayer;
    private boolean started = false;
    private boolean finished = false;
    private long waitStartMs = 0L;
    private long stableSinceMs = 0L;

    protected boolean shouldShowSplash() {
        return true;
    }

    protected boolean waitForHdmiSync() {
        return true;
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        if (!shouldShowSplash()) {
            forwardInstant();
            return;
        }
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                | WindowManager.LayoutParams.FLAG_FULLSCREEN);
        hideSystemUi();

        splashView = new GalaxyTvSplashView(this, this);
        setContentView(splashView);

        waitStartMs = SystemClock.uptimeMillis();
        stableSinceMs = 0L;
        if (waitForHdmiSync()) {
            Log.i(TAG, "Holding pure black until HDMI display + HDMI audio are continuously stable...");
            handler.post(this);
        } else {
            beginAnimation();
        }
    }

    @Override
    public void run() {
        if (finished || started) return;
        long now = SystemClock.uptimeMillis();
        boolean dispOk = hasExternalDisplay();
        AudioDeviceInfo hdmiAudio = findHdmiAudioDevice();

        if (dispOk && hdmiAudio != null) {
            if (stableSinceMs == 0L) {
                stableSinceMs = now;
                Log.i(TAG, "HDMI display + HDMI audio detected; settling " + HDMI_STABLE_MS + "ms for TV lock...");
            }
            if (now - stableSinceMs >= HDMI_STABLE_MS) {
                Log.i(TAG, "HDMI stable for " + (now - stableSinceMs) + "ms -> starting Galaxy TV animation & chime on TV!");
                beginAnimation();
                return;
            }
        } else {
            if (stableSinceMs != 0L) {
                Log.i(TAG, "HDMI bounced during link training (disp=" + dispOk + ", audio=" + (hdmiAudio != null) + "); resetting settle timer");
                stableSinceMs = 0L;
            }
            if (now - waitStartMs >= NO_HDMI_GIVEUP_MS) {
                Log.i(TAG, "No HDMI TV connected after " + NO_HDMI_GIVEUP_MS + "ms -> opening Glass Launcher cleanly");
                forwardInstant();
                return;
            }
        }
        handler.postDelayed(this, 200L);
    }

    private boolean hasExternalDisplay() {
        try {
            DisplayManager dm = (DisplayManager) getSystemService(Context.DISPLAY_SERVICE);
            if (dm == null) return false;
            Display[] pres = dm.getDisplays(DisplayManager.DISPLAY_CATEGORY_PRESENTATION);
            if (pres != null && pres.length > 0) return true;
            Display[] all = dm.getDisplays();
            return all != null && all.length > 1;
        } catch (Throwable ignored) {
            return false;
        }
    }

    private AudioDeviceInfo findHdmiAudioDevice() {
        try {
            AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
            if (am == null) return null;
            AudioDeviceInfo[] outs = am.getDevices(AudioManager.GET_DEVICES_OUTPUTS);
            if (outs == null) return null;
            for (AudioDeviceInfo d : outs) {
                int type = d.getType();
                if (type == AudioDeviceInfo.TYPE_HDMI || type == AudioDeviceInfo.TYPE_HDMI_ARC) {
                    return d;
                }
            }
        } catch (Throwable ignored) {}
        return null;
    }

    private void beginAnimation() {
        if (started || finished) return;
        started = true;
        if (splashView != null) {
            splashView.start();
        }
    }

    protected void hideSystemUi() {
        getWindow().getDecorView().setSystemUiVisibility(
                View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                | View.SYSTEM_UI_FLAG_FULLSCREEN
                | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);
    }

    @Override
    public void onAudioCue() {
        try {
            AudioDeviceInfo hdmiDev = findHdmiAudioDevice();
            if (hdmiDev == null) {
                Log.i(TAG, "Skipping chime: no HDMI audio output (never play on phone speaker)");
                return;
            }
            releaseAudio();
            mediaPlayer = new MediaPlayer();
            mediaPlayer.setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build());
            mediaPlayer.setPreferredDevice(hdmiDev);
            android.content.res.AssetFileDescriptor afd = getResources().openRawResourceFd(R.raw.boot_chime);
            if (afd != null) {
                mediaPlayer.setDataSource(afd.getFileDescriptor(), afd.getStartOffset(), afd.getLength());
                afd.close();
                mediaPlayer.setVolume(0.90f, 0.90f);
                mediaPlayer.prepare();
                mediaPlayer.start();
                Log.i(TAG, "Playing cinema bass chime strictly over HDMI audio");
            }
        } catch (Throwable t) {
            Log.w(TAG, "Chime playback error: " + t);
        }
    }

    @Override
    public void onAnimationDone() {
        launchGlassLauncher();
    }

    protected void forwardInstant() {
        if (finished) return;
        finished = true;
        handler.removeCallbacksAndMessages(null);
        try {
            Intent i = new Intent(Intent.ACTION_MAIN);
            i.setComponent(new ComponentName("com.preetknight.glasstv", "com.preetknight.glasstv.MainActivity"));
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
            startActivity(i);
            overridePendingTransition(0, 0);
        } catch (Throwable ignored) {}
        finish();
    }

    protected void launchGlassLauncher() {
        if (finished) return;
        finished = true;
        handler.removeCallbacksAndMessages(null);
        try {
            Intent i = new Intent(Intent.ACTION_MAIN);
            i.setComponent(new ComponentName("com.preetknight.glasstv", "com.preetknight.glasstv.MainActivity"));
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
            startActivity(i);
            overridePendingTransition(android.R.anim.fade_in, android.R.anim.fade_out);
        } catch (Throwable ignored) {}
        finish();
    }

    @Override
    public boolean onKeyDown(int keyCode, KeyEvent event) {
        return true;
    }

    private void releaseAudio() {
        if (mediaPlayer != null) {
            try { mediaPlayer.stop(); } catch (Throwable ignored) {}
            try { mediaPlayer.release(); } catch (Throwable ignored) {}
            mediaPlayer = null;
        }
    }

    @Override
    protected void onDestroy() {
        handler.removeCallbacksAndMessages(null);
        releaseAudio();
        super.onDestroy();
    }
}
