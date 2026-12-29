package com.chatallucan.app;

import android.annotation.SuppressLint;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import io.flutter.embedding.android.FlutterFragmentActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterFragmentActivity {
    private static final String DEEPLINK_CHANNEL = "com.chatallucan.app/deeplink";
    private MethodChannel deepLinkChannel;
    private String initialLink;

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

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        initialLink = extractLink(getIntent());

        deepLinkChannel = new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), DEEPLINK_CHANNEL);
        deepLinkChannel.setMethodCallHandler((call, result) -> {
            if ("getInitialLink".equals(call.method)) {
                String link = initialLink;
                initialLink = null;
                result.success(link);
            } else {
                result.notImplemented();
            }
        });
    }

    @Override
    protected void onNewIntent(@NonNull Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        final String link = extractLink(intent);
        if (link != null && !link.isEmpty()) {
            if (deepLinkChannel != null) {
                new Handler(Looper.getMainLooper()).post(() -> {
                    if (deepLinkChannel != null) {
                        deepLinkChannel.invokeMethod("onLink", link);
                    }
                });
            } else {
                initialLink = link;
            }
        }
    }

    private String extractLink(Intent intent) {
        if (intent == null) return null;
        String action = intent.getAction();
        Uri data = intent.getData();
        if (Intent.ACTION_VIEW.equals(action) && data != null) {
            return data.toString();
        }
        return null;
    }
}
