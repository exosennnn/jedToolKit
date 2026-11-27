package com.jedplatforms.jedtoolkit;

import android.app.ActivityManager;
import android.content.Context;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.BatteryManager;
import android.os.Build;
import android.os.Debug;
import android.os.Environment;
import android.os.StatFs;
import android.net.Uri;
import android.os.SystemClock;

import androidx.annotation.NonNull;

import java.io.File;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

/**
 * Real Android data for jedTerminal Lite. Only things an app may read about
 * itself and the device: no root, no extra permissions.
 *
 * Register from MainActivity.configureFlutterEngine:
 *   TerminalChannel.register(this, flutterEngine);
 */
public final class TerminalChannel {
    private static final String CHANNEL = "com.jedplatforms.jedtoolkit/terminal";

    private TerminalChannel() {}

    public static void register(@NonNull Context context, @NonNull FlutterEngine engine) {
        final Context app = context.getApplicationContext();
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler((call, result) -> {
                    try {
                        switch (call.method) {
                            case "device":  result.success(device()); break;
                            case "battery": result.success(battery(app)); break;
                            case "uptime":  result.success(uptime()); break;
                            case "storage": result.success(storage()); break;
                            case "meminfo": result.success(meminfo(app)); break;
                            case "ls":      result.success(ls(app)); break;
                            case "openUrl": result.success(openUrl(app, call.argument("url"))); break;
                            default:        result.notImplemented(); break;
                        }
                    } catch (Throwable t) {
                        result.error("TERMINAL_FAILED",
                                t.getMessage() != null ? t.getMessage() : t.getClass().getSimpleName(),
                                null);
                    }
                });
    }

    /** Opens a web page or mail composer in the user's own browser / mail app. */
    private static boolean openUrl(Context app, String url) {
        if (url == null || url.trim().isEmpty()) return false;
        try {
            Uri uri = Uri.parse(url.trim());
            String scheme = uri.getScheme() == null ? "" : uri.getScheme().toLowerCase();
            Intent i;
            if (scheme.equals("mailto")) {
                i = new Intent(Intent.ACTION_SENDTO, uri);
            } else if (scheme.equals("https") || scheme.equals("http")) {
                i = new Intent(Intent.ACTION_VIEW, uri);
            } else {
                return false; // only web and mail links are allowed
            }
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            app.startActivity(i);
            return true;
        } catch (ActivityNotFoundException e) {
            return false;
        }
    }

    private static String nn(String s) {
        return s == null ? "" : s;
    }

    private static Map<String, Object> device() {
        Map<String, Object> m = new HashMap<>();
        m.put("manufacturer", nn(Build.MANUFACTURER));
        m.put("brand", nn(Build.BRAND));
        m.put("model", nn(Build.MODEL));
        m.put("device", nn(Build.DEVICE));
        m.put("board", nn(Build.BOARD));
        m.put("hardware", nn(Build.HARDWARE));
        m.put("abis", Build.SUPPORTED_ABIS != null ? join(Build.SUPPORTED_ABIS) : "");
        m.put("release", nn(Build.VERSION.RELEASE));
        m.put("sdkInt", Build.VERSION.SDK_INT);
        m.put("securityPatch", Build.VERSION.SDK_INT >= 23 ? nn(Build.VERSION.SECURITY_PATCH) : "");
        m.put("kernel", nn(System.getProperty("os.version")));
        if (Build.VERSION.SDK_INT >= 31) {
            m.put("soc", (nn(Build.SOC_MANUFACTURER) + " " + nn(Build.SOC_MODEL)).trim());
        }
        return m;
    }

    private static String join(String[] a) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < a.length; i++) {
            if (i > 0) sb.append(", ");
            sb.append(a[i]);
        }
        return sb.toString();
    }

    private static Map<String, Object> battery(Context app) {
        Map<String, Object> m = new HashMap<>();
        Intent i = app.registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
        int level = -1;
        String state = "Unknown", health = "Unknown", plugged = "Unplugged";
        String tech = "";
        double tempC = Double.NaN;
        int mv = -1;
        if (i != null) {
            int raw = i.getIntExtra(BatteryManager.EXTRA_LEVEL, -1);
            int scale = i.getIntExtra(BatteryManager.EXTRA_SCALE, -1);
            if (raw >= 0 && scale > 0) level = Math.round(raw * 100f / scale);

            switch (i.getIntExtra(BatteryManager.EXTRA_STATUS, -1)) {
                case BatteryManager.BATTERY_STATUS_CHARGING:     state = "Charging"; break;
                case BatteryManager.BATTERY_STATUS_FULL:         state = "Full"; break;
                case BatteryManager.BATTERY_STATUS_DISCHARGING:  state = "Discharging"; break;
                case BatteryManager.BATTERY_STATUS_NOT_CHARGING: state = "Not charging"; break;
                default: break;
            }
            switch (i.getIntExtra(BatteryManager.EXTRA_HEALTH, -1)) {
                case BatteryManager.BATTERY_HEALTH_GOOD:                 health = "Good"; break;
                case BatteryManager.BATTERY_HEALTH_OVERHEAT:             health = "Overheat"; break;
                case BatteryManager.BATTERY_HEALTH_DEAD:                 health = "Dead"; break;
                case BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE:         health = "Over voltage"; break;
                case BatteryManager.BATTERY_HEALTH_UNSPECIFIED_FAILURE:  health = "Failure"; break;
                case BatteryManager.BATTERY_HEALTH_COLD:                 health = "Cold"; break;
                default: break;
            }
            int p = i.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0);
            if ((p & BatteryManager.BATTERY_PLUGGED_AC) != 0) plugged = "AC";
            else if ((p & BatteryManager.BATTERY_PLUGGED_USB) != 0) plugged = "USB";
            else if ((p & BatteryManager.BATTERY_PLUGGED_WIRELESS) != 0) plugged = "Wireless";

            int t = i.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, Integer.MIN_VALUE);
            if (t != Integer.MIN_VALUE) tempC = t / 10.0;
            mv = i.getIntExtra(BatteryManager.EXTRA_VOLTAGE, -1);
            tech = nn(i.getStringExtra(BatteryManager.EXTRA_TECHNOLOGY));
        }
        m.put("level", level);
        m.put("state", state);
        m.put("health", health);
        m.put("plugged", plugged);
        m.put("technology", tech);
        if (!Double.isNaN(tempC)) m.put("tempC", tempC);
        m.put("voltageMv", mv);
        return m;
    }

    private static Map<String, Object> uptime() {
        Map<String, Object> m = new HashMap<>();
        m.put("bootSec", SystemClock.elapsedRealtime() / 1000L);  // includes deep sleep
        m.put("awakeSec", SystemClock.uptimeMillis() / 1000L);    // excludes deep sleep
        return m;
    }

    private static Map<String, Object> storage() {
        File data = Environment.getDataDirectory();
        StatFs stat = new StatFs(data.getPath());
        Map<String, Object> m = new HashMap<>();
        m.put("path", data.getPath());
        m.put("totalBytes", stat.getTotalBytes());
        m.put("freeBytes", stat.getAvailableBytes());
        return m;
    }

    private static Map<String, Object> meminfo(Context app) {
        ActivityManager am = (ActivityManager) app.getSystemService(Context.ACTIVITY_SERVICE);
        ActivityManager.MemoryInfo mi = new ActivityManager.MemoryInfo();
        if (am != null) am.getMemoryInfo(mi);
        Runtime rt = Runtime.getRuntime();
        Map<String, Object> m = new HashMap<>();
        m.put("totalBytes", mi.totalMem);
        m.put("availBytes", mi.availMem);
        m.put("thresholdBytes", mi.threshold);
        m.put("lowMemory", mi.lowMemory);
        m.put("appPssBytes", Debug.getPss() * 1024L); // Debug.getPss() is KB
        m.put("heapUsedBytes", rt.totalMemory() - rt.freeMemory());
        m.put("heapMaxBytes", rt.maxMemory());
        return m;
    }

    /** The app's private files directory (what Android lets the app list). */
    private static Map<String, Object> ls(Context app) {
        File dir = app.getFilesDir();
        List<Map<String, Object>> entries = new ArrayList<>();
        File[] files = dir.listFiles();
        if (files != null) {
            Arrays.sort(files, (a, b) -> a.getName().compareToIgnoreCase(b.getName()));
            for (File f : files) {
                Map<String, Object> e = new HashMap<>();
                e.put("name", f.getName());
                e.put("dir", f.isDirectory());
                e.put("size", f.isDirectory() ? 0L : f.length());
                entries.add(e);
            }
        }
        Map<String, Object> m = new HashMap<>();
        m.put("path", dir.getAbsolutePath());
        m.put("entries", entries);
        return m;
    }
}