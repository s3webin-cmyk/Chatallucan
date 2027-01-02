import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/Splash_Screen/controllers/QuickLogincontrooler.dart';
import 'package:chat_all_u_can/app/modules/Splash_Screen/views/LocationScreen.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';

class QuickLoginScreen extends StatefulWidget {
  const QuickLoginScreen({Key? key}) : super(key: key);

  @override
  State<QuickLoginScreen> createState() => _QuickLoginScreenState();
}

class _QuickLoginScreenState extends State<QuickLoginScreen> {
  QuickLoginController quickLoginController = Get.put(QuickLoginController());
  @override
  void initState() {
    quickLoginController.chooseName();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              color: Colors.black.withOpacity(0.5),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 30),
                    // Back Button
                    GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                      ),
                    ),
                    const SizedBox(height: 30),
                    Obx(() => Text(
                          quickLoginController.isLoginMode.value ? "Welcome Back" : "Create Account",
                          style: const TextStyle(
                            fontSize: 32,
                            fontFamily: 'abold',
                            color: Colors.white,
                          ),
                        )),
                    const SizedBox(height: 10),
                    Obx(() => Text(
                          quickLoginController.isLoginMode.value
                              ? "Log in to continue your journey"
                              : "Join our vibrant community today",
                          style: const TextStyle(
                            fontSize: 16,
                            fontFamily: 'amidum',
                            color: ThemeColor.offwhite,
                          ),
                        )),
                    const SizedBox(height: 40),

                    // Main Form Container (Glassmorphic)
                    Container(
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          /// Profile picture selection (Only for registration)
                          Obx(() => quickLoginController.isLoginMode.value
                              ? const SizedBox.shrink()
                              : Center(
                                  child: Column(
                                    children: [
                                      Stack(
                                        children: [
                                          GetBuilder<QuickLoginController>(
                                            builder: (controller) => Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                gradient: LinearGradient(
                                                  colors: [ThemeColor.pink, ThemeColor.purple],
                                                ),
                                              ),
                                              child: CircleAvatar(
                                                radius: 54,
                                                backgroundColor: ThemeColor.blackback,
                                                backgroundImage: (quickLoginController.proImage == null)
                                                    ? NetworkImage(controller.maleUser.value == true
                                                        ? "https://api.chatallucan.com/storage/male.png"
                                                        : "https://api.chatallucan.com/storage/female.png") as ImageProvider
                                                    : FileImage(quickLoginController.proImage!) as ImageProvider,
                                              ),
                                            ),
                                          ),
                                          Positioned(
                                            bottom: 5,
                                            right: 5,
                                            child: GestureDetector(
                                              onTap: () => Get.bottomSheet(barrierColor: Colors.transparent, picture()),
                                              child: Container(
                                                padding: const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: ThemeColor.pink,
                                                  shape: BoxShape.circle,
                                                  border: Border.all(color: ThemeColor.blackback, width: 2),
                                                ),
                                                child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      const Text(
                                        "Profile Picture",
                                        style: TextStyle(color: ThemeColor.offwhite, fontSize: 13, fontFamily: 'amidum'),
                                      ),
                                    ],
                                  ),
                                )),
                          Obx(() => quickLoginController.isLoginMode.value ? const SizedBox.shrink() : const SizedBox(height: 35)),

                          /// Gender selection (Only for registration)
                          Obx(() => quickLoginController.isLoginMode.value
                              ? const SizedBox.shrink()
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "GENDER",
                                      style: TextStyle(color: ThemeColor.white54, fontSize: 12, fontFamily: 'abold', letterSpacing: 1),
                                    ),
                                    const SizedBox(height: 15),
                                    Row(
                                      children: [
                                        _buildGenderItem(true, "Male", "Images/Gender/Color/Boy.png", "Images/Gender/B&W/Boy.png"),
                                        const SizedBox(width: 30),
                                        _buildGenderItem(false, "Female", "Images/Gender/Color/Girl.png", "Images/Gender/B&W/Girl.png"),
                                      ],
                                    ),
                                    const SizedBox(height: 35),
                                  ],
                                )),

                          /// Form Fields
                          const Text(
                            "ACCOUNT DETAILS",
                            style: TextStyle(color: ThemeColor.white54, fontSize: 12, fontFamily: 'abold', letterSpacing: 1),
                          ),
                          const SizedBox(height: 20),

                          /// User name (Only for registration)
                          Obx(() => quickLoginController.isLoginMode.value
                              ? const SizedBox.shrink()
                              : _buildTextField(
                                  controller: quickLoginController.nameController,
                                  hintText: "Username",
                                  icon: Icons.person_outline,
                                )),
                          Obx(() => quickLoginController.isLoginMode.value ? const SizedBox.shrink() : const SizedBox(height: 20)),

                          /// Login Method Toggle (Email OTP vs Quick Email) in Login Mode
                          Obx(() => quickLoginController.isLoginMode.value
                              ? Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.06),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: GestureDetector(
                                              onTap: () => quickLoginController.isOtpMode.value = true,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(vertical: 10),
                                                decoration: BoxDecoration(
                                                  color: quickLoginController.isOtpMode.value
                                                      ? ThemeColor.pink
                                                      : Colors.transparent,
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                alignment: Alignment.center,
                                                child: const Text(
                                                  "Email OTP",
                                                  style: TextStyle(color: Colors.white, fontFamily: 'abold', fontSize: 13),
                                                ),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: GestureDetector(
                                              onTap: () => quickLoginController.isOtpMode.value = false,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(vertical: 10),
                                                decoration: BoxDecoration(
                                                  color: !quickLoginController.isOtpMode.value
                                                      ? ThemeColor.pink
                                                      : Colors.transparent,
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                alignment: Alignment.center,
                                                child: const Text(
                                                  "Quick Email",
                                                  style: TextStyle(color: Colors.white, fontFamily: 'abold', fontSize: 13),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                  ],
                                )
                              : const SizedBox.shrink()),

                          /// Email
                          _buildTextField(
                            controller: quickLoginController.emailController,
                            hintText: "Email Address",
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 16),

                          /// Email OTP Input + Send OTP Button (when in Login + OTP Mode)
                          Obx(() {
                            if (!quickLoginController.isLoginMode.value || !quickLoginController.isOtpMode.value) {
                              return const SizedBox(height: 4);
                            }
                            final int cd = quickLoginController.otpCooldown.value;
                            return Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildTextField(
                                        controller: quickLoginController.otpController,
                                        hintText: "6-digit OTP",
                                        icon: Icons.lock_outline,
                                        keyboardType: TextInputType.number,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    GestureDetector(
                                      onTap: cd > 0 ? null : () => quickLoginController.sendEmailOtp(),
                                      child: Container(
                                        height: 54,
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        decoration: BoxDecoration(
                                          color: cd > 0
                                              ? Colors.white.withOpacity(0.12)
                                              : ThemeColor.purple,
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          cd > 0
                                              ? "${cd}s"
                                              : (quickLoginController.otpSent.value ? "Resend" : "Send OTP"),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontFamily: 'abold',
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                              ],
                            );
                          }),

                          /// Referral Code (Optional, only for registration)
                          Obx(() => (quickLoginController.isRegistrationRequired.value && !quickLoginController.isLoginMode.value)
                              ? _buildTextField(
                                  controller: quickLoginController.referralController,
                                  hintText: "Referral Code (Optional)",
                                  icon: Icons.card_giftcard_outlined,
                                )
                              : const SizedBox.shrink()),
                          Obx(() => (quickLoginController.isRegistrationRequired.value && !quickLoginController.isLoginMode.value)
                              ? const SizedBox(height: 20)
                              : const SizedBox.shrink()),

                          /// Location
                          Obx(() => quickLoginController.isLoginMode.value
                              ? const SizedBox.shrink()
                              : Column(
                                  children: [
                                    GestureDetector(
                                      onTap: () => Get.to(() => LocationScreen()),
                                      child: AbsorbPointer(
                                        child: _buildTextField(
                                          controller: quickLoginController.locationController,
                                          hintText: "Location",
                                          icon: Icons.location_on_outlined,
                                          suffixIcon: Icons.arrow_forward_ios,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                  ],
                                )),

                          /// Submit Button
                          GestureDetector(
                            onTap: () {
                              if (quickLoginController.isLoginMode.value) {
                                if (quickLoginController.isOtpMode.value) {
                                  quickLoginController.verifyEmailOtpLogin();
                                } else {
                                  quickLoginController.checkQuickLogin();
                                }
                              } else {
                                quickLoginController.submit();
                              }
                            },
                            child: Container(
                              height: 60,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [ThemeColor.pink, ThemeColor.purple],
                                ),
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: [
                                  BoxShadow(
                                    color: ThemeColor.pink.withOpacity(0.3),
                                    blurRadius: 15,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Obx(() => Text(
                                    quickLoginController.isLoginMode.value
                                        ? (quickLoginController.isOtpMode.value ? "VERIFY OTP & LOG IN" : "LOG IN")
                                        : "REGISTER / SIGN UP",
                                    style: const TextStyle(fontFamily: 'abold', fontSize: 16, color: Colors.white, letterSpacing: 1.5),
                                  )),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Center(
                            child: GestureDetector(
                              onTap: () {
                                quickLoginController.isLoginMode.value = !quickLoginController.isLoginMode.value;
                                quickLoginController.isRegistrationRequired.value = !quickLoginController.isLoginMode.value;
                              },
                              child: Obx(() => RichText(
                                    text: TextSpan(
                                      style: const TextStyle(fontSize: 14, fontFamily: 'amidum'),
                                      children: [
                                        TextSpan(
                                          text: quickLoginController.isLoginMode.value
                                              ? "Don't have an account? "
                                              : "Already have an account? ",
                                          style: const TextStyle(color: Colors.white70),
                                        ),
                                        TextSpan(
                                          text: quickLoginController.isLoginMode.value ? "Sign Up" : "Log In",
                                          style: TextStyle(color: ThemeColor.pink, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  )),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 50),
                  ],
                ),
              ),
            ),
          ),
          /// Loading HUD
          Obx(() => quickLoginController.isLoading.value
              ? Container(
                  color: ThemeColor.black54,
                  child: const Center(
                    child: CircularProgressIndicator(color: ThemeColor.pink),
                  ),
                )
              : const SizedBox.shrink()),
        ],
      ),
    );
  }

  Widget _buildGenderItem(bool isMale, String label, String colorImg, String bwImg) {
    return Obx(() {
      bool isSelected = isMale ? quickLoginController.maleUser.value : quickLoginController.femaleUser.value;
      return GestureDetector(
        onTap: () {
          quickLoginController.maleUser.value = isMale;
          quickLoginController.femaleUser.value = !isMale;
        },
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? ThemeColor.pink : ThemeColor.white24,
                  width: 2,
                ),
                boxShadow: isSelected
                    ? [BoxShadow(color: ThemeColor.pink.withOpacity(0.3), blurRadius: 10, spreadRadius: 2)]
                    : [],
              ),
              child: CircleAvatar(
                radius: 35,
                backgroundColor: Colors.transparent,
                backgroundImage: RemoteAssetService.instance.resolveImageProvider(isSelected ? colorImg : bwImg),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontFamily: isSelected ? 'abold' : 'amidum',
                color: isSelected ? Colors.white : Colors.white60,
              ),
            )
          ],
        ),
      );
    });
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    TextInputType? keyboardType,
    IconData? suffixIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white, fontFamily: 'amidum', fontSize: 16),
        cursorColor: ThemeColor.pink,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: ThemeColor.white38, fontFamily: 'alight', fontSize: 15),
          prefixIcon: Icon(icon, color: ThemeColor.offwhite, size: 22),
          suffixIcon: suffixIcon != null ? Icon(suffixIcon, color: ThemeColor.white38, size: 16) : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        ),
      ),
    );
  }

  Container picture() {
    return Container(
      height: 160,
      decoration: BoxDecoration(
          color: ThemeColor.blackback,
          borderRadius:
              const BorderRadius.only(topRight: Radius.circular(22), topLeft: Radius.circular(22))),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(
            height: 6,
          ),
          Align(
            alignment: Alignment.center,
            child: Container(
              height: 6,
              width: 70,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(50),
                color: ThemeColor.skyBlue,
              ),
            ),
          ),
          const SizedBox(
            height: 5,
          ),
          Divider(
            height: 1,
            color: ThemeColor.grayinsta.withOpacity(0.16),
            thickness: 0.8,
          ),
          const SizedBox(
            height: 15,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 15, right: 15),
            child: InkWell(
              onTap: () => quickLoginController.cameraImage(),
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: Colors.white,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    const SizedBox(
                      width: 10,
                    ),
                    SizedBox(
                      height: 26,
                      width: 26,
                      child: ImageIcon(const AssetImage("Images/Message/camera.png"),
                          color: Colors.white),
                    ),
                    const SizedBox(
                      width: 10,
                    ),
                    Text(
                      "Take a photo",
                      style: TextStyle(fontFamily: 'amidum', fontSize: 15, color: ThemeColor.blackback),
                    )
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(
            height: 10,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 15, right: 15),
            child: InkWell(
              onTap: () => quickLoginController.pickImage(),
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: Colors.white,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    const SizedBox(
                      width: 10,
                    ),
                    SizedBox(
                      height: 26,
                      width: 26,
                      child: ImageIcon(
                        const AssetImage("Images/Message/gallery2.png"),
                        color: ThemeColor.blackback,
                      ),
                    ),
                    const SizedBox(
                      width: 10,
                    ),
                    Text(
                      "Choose from your file",
                      style: TextStyle(fontFamily: 'amidum', fontSize: 15, color: ThemeColor.white),
                    )
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(
            height: 15,
          ),
        ],
      ),
    );
  }
}
