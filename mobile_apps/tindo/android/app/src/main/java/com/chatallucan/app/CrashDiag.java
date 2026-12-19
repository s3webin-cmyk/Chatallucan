package com.chatallucan.app;

import android.content.Context;
import java.io.File;

public class CrashDiag {
    private static boolean loaded = false;

    static {
        try {
            System.loadLibrary("crashdiag");
            loaded = true;
        } catch (Throwable ignored) {
            loaded = false;
        }
    }

    public static void installWithContext(Context ctx) {
        if (!loaded || ctx == null) return;
        try {
            File f = new File(ctx.getFilesDir(), "native_crash.txt");
            install(f.getAbsolutePath());
        } catch (Throwable ignored) {}
    }

    public static void step(String s) {
        if (!loaded || s == null) return;
        try {
            setStep(s);
        } catch (Throwable ignored) {}
    }

    public static native void install(String crashFilePath);
    public static native void setStep(String step);
}
