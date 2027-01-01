import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/custom/AgeVerificationDialog.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/my_app_controller.dart';
import 'package:chat_all_u_can/app/modules/Splash_Screen/controllers/QuickLogincontrooler.dart';

class LoginView extends StatelessWidget {
  const LoginView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    MyAppController myAppController = Get.put(MyAppController());
    QuickLoginController quickLoginController = Get.put(QuickLoginController());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!AgeVerificationDialog.isVerified) {
        AgeVerificationDialog.ensureVerified();
      }
    });

    return Scaffold(
        backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background Image with Dark Overlay
          Container(
            height: Get.height,
            width: Get.width,
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(AppImages.splashBG),
                fit: BoxFit.cover,
              ),
            ),
            child: Container(
              color: Colors.black.withOpacity(0.4),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  // App Logo with Glassmorphism
                  Container(
                    height: 140,
                    width: 140,
                    decoration: BoxDecoration(
                      color: ThemeColor.blackOverlay.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ThemeColor.blackOverlay.withOpacity(0.2),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                      child: Image.asset(
                        AppImages.appIcon,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => Image.asset(
                          "Images/chatallucan_logo.png",
                          fit: BoxFit.contain,
                        ),
                      ),
                  ),
                  const SizedBox(height: 30),
                  Text(
                    "Chat All U Can".toUpperCase(),
                    style: const TextStyle(
                      fontSize: 32,
                      fontFamily: 'abold',
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 2,
                    width: 40,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [ThemeColor.pink, ThemeColor.purple],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    "High Quality Live Streaming Community",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontFamily: 'amidum',
                      color: ThemeColor.offwhite,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(flex: 3),
                  // Login Options Card (Glassmorphic)
                  Container(
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      color: ThemeColor.blackOverlay.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: ThemeColor.blackOverlay.withOpacity(0.1),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        // Google Sign-In Button
                        Obx(() => _buildLoginButton(
                              iconData: Icons.g_mobiledata_rounded,
                              label: myAppController.isGoogleLoading.value
                                  ? "SIGNING IN..."
                                  : "CONTINUE WITH GOOGLE",
                              onTap: myAppController.isGoogleLoading.value
                                  ? () {}
                                  : () => myAppController.googleLogin(),
                              isGradient: true,
                              isLoading: myAppController.isGoogleLoading.value,
                            )),
                        const SizedBox(height: 14),
                        // Login Button (Email)
                        _buildLoginButton(
                          iconPath: "Images/rocket.png",
                          label: "CONTINUE WITH EMAIL",
                          onTap: () => quickLoginController.goToLogin(),
                          isGradient: false,
                        ),
                        const SizedBox(height: 14),
                        // Sign Up / Register Button
                        _buildLoginButton(
                          iconPath: "Images/new_dis/user.png",
                          label: "SIGN UP / REGISTER",
                          onTap: () => quickLoginController.goToRegistration(),
                          isGradient: false,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  // Terms and Privacy
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: const TextStyle(
                          color: ThemeColor.white54,
                          fontSize: 11,
                          fontFamily: 'alight',
                        ),
                        children: [
                          const TextSpan(text: "By continuing, you agree to our\n"),
                          TextSpan(
                            text: "Terms of Use",
                            style: TextStyle(
                              color: ThemeColor.pink,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const TextSpan(text: " & "),
                          TextSpan(
                            text: "Privacy Policy",
                            style: TextStyle(
                              color: ThemeColor.pink,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginButton({
    String? iconPath,
    IconData? iconData,
    required String label,
    required VoidCallback onTap,
    required bool isGradient,
    bool isLoading = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 60,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: isGradient
              ? LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [ThemeColor.pink, ThemeColor.purple],
                )
              : null,
          color: isGradient ? null : Colors.white.withOpacity(0.08),
          border: isGradient ? null : Border.all(color: Colors.white.withOpacity(0.25), width: 1.2),
          boxShadow: isGradient
              ? [
                  BoxShadow(
                    color: ThemeColor.pink.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            else if (iconData != null)
              Icon(
                iconData,
                size: 28,
                color: isGradient ? Colors.white : const Color(0xFFFFD700),
              )
            else if (iconPath != null)
              Image.asset(
                iconPath,
                height: 22,
                width: 22,
                color: isGradient ? Colors.white : const Color(0xFFFFD700),
              ),
            const SizedBox(width: 15),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontFamily: 'abold',
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
