package com.preetknight.galaxytvsplash;

import android.content.Intent;
import android.content.SharedPreferences;
import android.provider.Settings;

public final class HomeRouterActivity extends SplashActivity {

    private static final String PREFS = "galaxy_tv_boot_prefs";
    private static final String KEY_BOOT_COUNT = "last_boot_count";

    @Override
    protected boolean shouldShowSplash() {
        int currentBoot = Settings.Global.getInt(getContentResolver(), "boot_count", 0);
        SharedPreferences prefs = getSharedPreferences(PREFS, MODE_PRIVATE);
        int lastBoot = prefs.getInt(KEY_BOOT_COUNT, -1);
        if (currentBoot == lastBoot && lastBoot != -1) {
            return false;
        }
        prefs.edit().putInt(KEY_BOOT_COUNT, currentBoot).apply();
        return true;
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        forwardInstant();
    }
}
