package com.chatallucan.app;

import android.annotation.SuppressLint;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.os.Build;
import android.os.Handler;
import android.util.Log;
import androidx.annotation.Nullable;
import io.flutter.app.FlutterApplication;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import org.json.JSONObject;

public class ChatAllUCanApplication extends FlutterApplication {
    private static final String DIAG_URL = "https://api.chatallucan.com/_diag/log";

    public static void sendDiagAsync(final String tag, final String msg) {
        new Thread(() -> sendDiagBlocking(tag, msg, 1500)).start();
    }

    public static void sendDiagBlocking(String tag, String msg, int timeoutMs) {
        HttpURLConnection conn = null;
        try {
            URL url = new URL(DIAG_URL);
            conn = (HttpURLConnection) url.openConnection();
            conn.setRequestMethod("POST");
            conn.setConnectTimeout(timeoutMs);
            conn.setReadTimeout(timeoutMs);
            conn.setDoOutput(true);
            conn.setRequestProperty("Content-Type", "application/json; charset=UTF-8");
            JSONObject obj = new JSONObject();
            obj.put("src", "android");
            obj.put("tag", tag);
            obj.put("msg", msg);
            obj.put("sdk", Build.VERSION.SDK_INT);
            obj.put("model", Build.MANUFACTURER + " " + Build.MODEL);
            byte[] bytes = obj.toString().getBytes(StandardCharsets.UTF_8);
            try (OutputStream os = conn.getOutputStream()) {
                os.write(bytes);
            }
            conn.getResponseCode();
        } catch (Throwable ignored) {
        } finally {
            if (conn != null) conn.disconnect();
        }
    }

    @Override
    public void onCreate() {
        super.onCreate();
        CrashDiag.installWithContext(this);
        CrashDiag.step("APP_ONCREATE");
        String appVer = "unknown";
        try {
            android.content.pm.PackageInfo pInfo = getPackageManager().getPackageInfo(getPackageName(), 0);
            long vCode = (Build.VERSION.SDK_INT >= 28) ? pInfo.getLongVersionCode() : pInfo.versionCode;
            appVer = "v" + pInfo.versionName + "+" + vCode;
        } catch (Throwable ignored) {}
        sendDiagAsync("APP_START", appVer + " sdk=" + Build.VERSION.SDK_INT
                + " model=" + Build.MANUFACTURER + " " + Build.MODEL
                + " abis=" + Arrays.toString(Build.SUPPORTED_ABIS));
        try {
            File nativeCrashFile = new File(getFilesDir(), "native_crash.txt");
            if (nativeCrashFile.exists() && nativeCrashFile.length() > 0) {
                try (FileInputStream fis = new FileInputStream(nativeCrashFile);
                     ByteArrayOutputStream bos = new ByteArrayOutputStream()) {
                    byte[] buf = new byte[4096];
                    int n;
                    while ((n = fis.read(buf)) > 0) {
                        bos.write(buf, 0, n);
                    }
                    String nativeTrace = bos.toString("UTF-8");
                    nativeCrashFile.delete();
                    if (!nativeTrace.isEmpty()) {
                        sendDiagAsync("NATIVE_PREV_CRASH", nativeTrace);
                    }
                }
            }
        } catch (Throwable ignored) {}
        try {
            SharedPreferences prefs = getSharedPreferences("diag_prefs", MODE_PRIVATE);
            String pending = prefs.getString("last_crash", null);
            if (pending != null && !pending.isEmpty()) {
                prefs.edit().remove("last_crash").apply();
                sendDiagAsync("JAVA_PREV_CRASH", pending);
            }
        } catch (Throwable ignored) {}

        final Thread.UncaughtExceptionHandler defaultHandler = Thread.getDefaultUncaughtExceptionHandler();
        Thread.setDefaultUncaughtExceptionHandler((thread, throwable) -> {
            final String stack = "Thread=" + thread.getName() + "\n" + Log.getStackTraceString(throwable);
            try {
                getSharedPreferences("diag_prefs", MODE_PRIVATE)
                        .edit()
                        .putString("last_crash", stack)
                        .commit();
            } catch (Throwable ignored) {}
            Thread t = new Thread(() -> sendDiagBlocking("JAVA_UNCAUGHT", stack, 1800));
            t.start();
            try {
                t.join(1900);
            } catch (InterruptedException ignored) {}
            if (defaultHandler != null) {
                defaultHandler.uncaughtException(thread, throwable);
            }
        });
    }

    @Override
    @SuppressLint("UnspecifiedRegisterReceiverFlag")
    public Intent registerReceiver(@Nullable BroadcastReceiver receiver, IntentFilter filter) {
        if (receiver != null && Build.VERSION.SDK_INT >= 34 && getApplicationInfo().targetSdkVersion >= 34) {
            try {
                return super.registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED);
            } catch (SecurityException se) {
                return super.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED);
            }
        }
        return super.registerReceiver(receiver, filter);
    }

    @Override
    @SuppressLint("UnspecifiedRegisterReceiverFlag")
    public Intent registerReceiver(
            @Nullable BroadcastReceiver receiver,
            IntentFilter filter,
            @Nullable String broadcastPermission,
            @Nullable Handler scheduler) {
        if (receiver != null && Build.VERSION.SDK_INT >= 34 && getApplicationInfo().targetSdkVersion >= 34) {
            try {
                return super.registerReceiver(receiver, filter, broadcastPermission, scheduler, Context.RECEIVER_EXPORTED);
            } catch (SecurityException se) {
                return super.registerReceiver(receiver, filter, broadcastPermission, scheduler, Context.RECEIVER_NOT_EXPORTED);
            }
        }
        return super.registerReceiver(receiver, filter, broadcastPermission, scheduler);
    }
}
