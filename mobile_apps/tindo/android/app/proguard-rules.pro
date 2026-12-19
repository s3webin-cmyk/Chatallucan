# Stripe: optional push-provisioning classes are not bundled (R8 missing_rules.txt)
-dontwarn com.stripe.android.pushProvisioning.**
-dontwarn com.reactnativestripesdk.**

# Razorpay
-keepattributes *Annotation*
-dontwarn com.razorpay.**
-keep class com.razorpay.** {*;}
-optimizations !method/inlining/*
-keepclasseswithmembers class * {
  public void onPayment*(...);
}

# Agora RTC & Iris native/JNI classes
-dontwarn io.agora.**
-keep class io.agora.** { *; }
-keep class com.chatallucan.app.** { *; }
