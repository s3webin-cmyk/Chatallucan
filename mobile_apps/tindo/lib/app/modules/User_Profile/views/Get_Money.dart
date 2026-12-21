// ignore_for_file: must_be_immutable

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:chat_all_u_can/app/WebPages/contactSupportWeb.dart';
import 'package:chat_all_u_can/app/WebPages/howToWithdrawWeb.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import '../../../data/APP_variables/AppVariable.dart' as app_vars;
import 'package:chat_all_u_can/app/modules/My_App/views/Broadcast_Screen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/Request_Verification.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/WithdrawalController.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/WithdrawalDetails.dart';

class GetMoney extends StatelessWidget {
  GetMoney({super.key});
  WithdrawalController withdrawalController = Get.put(WithdrawalController());
  TextEditingController exchangeAmountController = TextEditingController();
  
  // SAFE CALCULATION: Prevent division by zero if settings are not yet loaded
  double get minimumDollar {
    if (app_vars.plusdiamond.value == 0) return 0.0;
    return (app_vars.withdrawLimit.value * 1.0) / app_vars.plusdiamond.value;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: ThemeColor.blackback,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Get.back(),
          child: const ImageIcon(
            AssetImage("Images/new_dis/back.png"),
            size: 20,
            color: Colors.white,
          ),
        ),
        title: Text(
          "Withdraw money",
          style: TextStyle(fontFamily: 'AvenirNextLTPro-Demi', fontSize: 19, color: ThemeColor.white),
        ),
        actions: [
          GestureDetector(
            onTap: () {
              Get.bottomSheet(barrierColor: Colors.transparent, menuSheet());
            },
            child: Icon(
              Icons.more_vert_outlined,
              size: 25,
              color: ThemeColor.grayIcon,
            ),
          ),
          const SizedBox(width: 15),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Obx(() => app_vars.userDiamond.value <= app_vars.withdrawLimit.value
            ? GestureDetector(
                onTap: () {
                  Get.to(() => const BroadCastScreen());
                },
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    color: ThemeColor.pink,
                    borderRadius: BorderRadius.circular(50),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Image.asset(
                        "Images/Center_Tab/video-camera.png",
                        color: Colors.white,
                        height: 25,
                        width: 25,
                      ),
                      const SizedBox(
                        width: 10,
                      ),
                      Text(
                        "Go Live",
                        style: TextStyle(color: ThemeColor.white, fontFamily: 'abold', fontSize: 20),
                      )
                    ],
                  ),
                ),
              ).paddingSymmetric(horizontal: 15, vertical: 5)
            : GestureDetector(
                onTap: () {
                  if (app_vars.userDiamond.value >= app_vars.withdrawLimit.value) {
                    Get.to(() => const WithdrawalDetails())!.then((value) => withdrawalController.getWithdrawList());
                  } else {
                    Fluttertoast.showToast(
                        msg: "You need more coins to withdraw!",
                        toastLength: Toast.LENGTH_SHORT,
                        gravity: ToastGravity.CENTER,
                        timeInSecForIosWeb: 1,
                        backgroundColor: ThemeColor.white,
                        textColor: ThemeColor.pink,
                        fontSize: 16.0);
                  }
                },
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    color: ThemeColor.pink,
                    borderRadius: BorderRadius.circular(50),
                    border: Border.all(color: Colors.transparent, width: 1.5),
                  ),
                  child: Center(
                    child: Text("Withdraw now", style: TextStyle(fontFamily: 'abold', color: ThemeColor.white, fontSize: 18)),
                  ),
                ),
              ).paddingSymmetric(horizontal: 15, vertical: 5)),
      ),
      body: SafeArea(
          child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Column(
          children: [
            const SizedBox(height: 15),
            Container(
              height: 156,
              width: Get.width,
              decoration: BoxDecoration(
                image: appMediaDecorationImage("Images/withdraw_backgroud.png", fit: BoxFit.cover),
                color: Colors.purple,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 22, top: 18, bottom: 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Text(
                          "Available Coin",
                          style: TextStyle(fontSize: 17, fontFamily: 'abold', color: ThemeColor.white),
                        ),
                        Obx(() => Text(
                          "${app_vars.userDiamond.value}",
                          style: TextStyle(fontSize: 36, fontFamily: 'abold', color: ThemeColor.white),
                        )),
                        Container(
                          height: 30,
                          width: 120,
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: ThemeColor.white10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.diamond,
                                color: Colors.amber,
                                size: 18,
                              ),
                              Obx(() => Text(
                                " ${app_vars.plusdiamond.value} = \$1.00 ",
                                style: TextStyle(fontSize: 14.4, fontFamily: 'abold', color: ThemeColor.white),
                              )),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 30),
                      child: Icon(
                        Icons.diamond_rounded,
                        color: Colors.white.withOpacity(0.2),
                        size: 110,
                      ),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 15),
            Container(
              height: 98,
              width: Get.width,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ThemeColor.white10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Row(
                    children: [
                      Text(
                        "Only ",
                        style: TextStyle(color: ThemeColor.white, fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                      const Icon(
                        Icons.diamond,
                        color: Colors.amber,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Obx(() => Text(
                        (app_vars.userDiamond.value < app_vars.withdrawLimit.value) ? " ${app_vars.withdrawLimit.value - app_vars.userDiamond.value} left to get" : "0 left to get",
                        style: TextStyle(color: ThemeColor.white, fontSize: 13, fontWeight: FontWeight.w500),
                      )),
                    ],
                  ),
                  Obx(() => Text(
                    "\$${minimumDollar.toStringAsFixed(2)}",
                    style: TextStyle(fontFamily: 'AvenirNextLTPro-Demi', color: ThemeColor.pink, fontSize: 25),
                  )),
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.black,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: Obx(() => LinearProgressIndicator(
                        backgroundColor: Colors.black,
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.pink),
                        value: (app_vars.withdrawLimit.value > 0) 
                            ? (app_vars.userDiamond.value / app_vars.withdrawLimit.value).toDouble().clamp(0.0, 1.0) 
                            : 0.0,
                      )),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // EXCHANGE SECTION
            Container(
              width: Get.width,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: ThemeColor.grayinsta.withOpacity(0.1),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ThemeColor.white10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Exchange Coins for Coins",
                    style: TextStyle(color: ThemeColor.white, fontSize: 16, fontFamily: 'abold'),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "Rate: 3 Coins = 1 Coin",
                    style: TextStyle(color: ThemeColor.grayIcon, fontSize: 12, fontFamily: 'amidum'),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: exchangeAmountController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: "Enter coins",
                            hintStyle: TextStyle(color: ThemeColor.grayIcon, fontSize: 14),
                            filled: true,
                            fillColor: Colors.black,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: ThemeColor.white10),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: ThemeColor.white10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 100,
                        child: ElevatedButton(
                          onPressed: () {
                             int? coins = int.tryParse(exchangeAmountController.text);
                             if (coins != null && coins >= 3) {
                               withdrawalController.exchangeDiamonds(coins);
                               exchangeAmountController.clear();
                             } else {
                               Fluttertoast.showToast(msg: "Enter valid amount (Min 3)");
                             }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ThemeColor.pink,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: EdgeInsets.zero,
                          ),
                          child: const Text("Exchange", style: TextStyle(color: Colors.white)),
                        ),
                      )
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Obx(() => withdrawalController.getWithdrawListLoading.value
                ? Container(
                    height: 100,
                    alignment: Alignment.center,
                    child: CircularProgressIndicator(color: ThemeColor.pink),
                  )
                : (withdrawalController.withdrawList?.withdrawRequest?.isNotEmpty ?? false)
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 20, bottom: 10),
                            child: Text(
                              "Transaction History",
                              style: TextStyle(fontSize: 19, fontFamily: 'AvenirNextLTPro-Demi', color: ThemeColor.white),
                            ),
                          ),
                          ListView.builder(
                            shrinkWrap: true,
                            itemCount: withdrawalController.withdrawList?.withdrawRequest?.length ?? 0,
                            physics: const NeverScrollableScrollPhysics(),
                            itemBuilder: (context, index) {
                              var withdrawList = withdrawalController.withdrawList!.withdrawRequest![index];
                              double dollarAmount = withdrawList.diamond! / app_vars.plusdiamond.value;
                              DateTime date = DateFormat("M/d/yyyy").parse(withdrawList.date.toString());
                              String convertedDate = DateFormat('MM/dd/yyyy hh:mm a').format(date);
                              return Container(
                                height: 70,
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                                decoration: BoxDecoration(
                                  color: ThemeColor.grayinsta.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.diamond,
                                      color: Colors.amber,
                                      size: 32,
                                    ),
                                    const SizedBox(width: 18),
                                    Text(withdrawList.paymentGateway.toString(),
                                        style: TextStyle(
                                          fontFamily: 'AvenirNextLTPro-Demi',
                                          fontSize: 20,
                                          color: ThemeColor.white,
                                        )),
                                    const Spacer(),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              height: 23,
                                              padding: const EdgeInsets.symmetric(horizontal: 14),
                                              decoration: BoxDecoration(
                                                color: withdrawList.status == 0
                                                    ? const Color(0xffEFEFEF)
                                                    : withdrawList.status == 1
                                                        ? const Color(0xffDBFFC4)
                                                        : withdrawList.status == 2
                                                            ? const Color(0xffFFE9E9)
                                                            : null,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  withdrawList.status == 0
                                                      ? "Pending"
                                                      : withdrawList.status == 1
                                                          ? "Approve"
                                                          : withdrawList.status == 2
                                                              ? "Decline"
                                                              : "",
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontFamily: 'abold',
                                                    color: withdrawList.status == 0
                                                        ? ThemeColor.textGray
                                                        : withdrawList.status == 1
                                                            ? const Color(0xff218F17)
                                                            : withdrawList.status == 2
                                                                ? const Color(0xffFF2B2B)
                                                                : null,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              "\$ ${dollarAmount.toStringAsFixed(2)}",
                                              style: TextStyle(
                                                fontSize: 17,
                                                fontFamily: 'AvenirNextLTPro-Demi',
                                                color: withdrawList.status == 0
                                                    ? ThemeColor.textGray
                                                    : withdrawList.status == 1
                                                        ? const Color(0xff218F17)
                                                        : withdrawList.status == 2
                                                            ? const Color(0xffFF2B2B)
                                                            : null,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          convertedDate,
                                          style: TextStyle(
                                              fontSize: 11, fontFamily: 'AvenirNextLTPro-Demi', color: ThemeColor.white),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      )
                    : const SizedBox.shrink()),
          ],
        ),
      )),
    );
  }

  Container menuSheet() {
    return Container(
      height: 155,
      decoration: BoxDecoration(
        color: ThemeColor.blackback,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(14),
          topLeft: Radius.circular(14),
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.only(left: 15, right: 15),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(
            height: 8,
          ),
          Container(
            height: 6.5,
            width: 55,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(50),
              color: ThemeColor.pink,
            ),
          ),
          const SizedBox(
            height: 15,
          ),
          SizedBox(
            height: 55,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  "Images/User_Profile/information.png",
                  height: 25,
                  width: 25,
                  color: Colors.white,
                ),
                const SizedBox(
                  width: 25,
                ),
                GestureDetector(
                  onTap: () => Get.to(() => const HowToWithdrawWeb()),
                  child: const Text(
                    "how to withdraw earnings",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontFamily: 'amidum',
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 55,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  "Images/User_Profile/rubber-ring.png",
                  height: 25,
                  width: 25,
                  color: Colors.white,
                ),
                const SizedBox(
                  width: 20,
                ),
                GestureDetector(
                  onTap: () => Get.to(() => const ContactSupportWeb()),
                  child: const Text(
                    "Contact Support",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontFamily: 'amidum',
                    ),
                  ),
                ),
              ],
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
