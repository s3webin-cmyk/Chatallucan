import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/WithdrawalController.dart';

class WithdrawalDetails extends StatefulWidget {
  final String? details;
  final String? paymentGateway;
  final int? diamond;
  const WithdrawalDetails({
    Key? key,
    this.details,
    this.paymentGateway,
    this.diamond,
  }) : super(key: key);

  @override
  State<WithdrawalDetails> createState() => _WithdrawalDetailsState();
}

class _WithdrawalDetailsState extends State<WithdrawalDetails> {
  FocusNode commonFocusnode = FocusNode();
  WithdrawalController withdrawalController = Get.put(WithdrawalController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColor.blackback,
      body: SafeArea(
        child: SizedBox(
          height: Get.height,
          width: Get.width,
          child: Obx(
            () => withdrawalController.isLoading.value
                ? Center(child: CircularProgressIndicator(color: ThemeColor.pink))
                : SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => Get.back(),
                              child: ImageIcon(
                                const AssetImage(
                                  "Images/new_dis/back.png",
                                ),
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 15),
                            Text("Enter your details",
                                style: TextStyle(
                                  color: ThemeColor.white,
                                  fontSize: 25,
                                  fontFamily: "abold",
                                )),
                          ],
                        ).paddingOnly(bottom: 20),
                        
                        // New Amount Selection Field
                        Text(
                          "Amount of Diamonds",
                          style: TextStyle(color: ThemeColor.white, fontFamily: 'amidum', fontSize: 16),
                        ).paddingOnly(bottom: 10),
                        Container(
                          width: Get.width,
                          padding: const EdgeInsets.symmetric(horizontal: 10.0),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15.0),
                            border: Border.all(color: ThemeColor.pink, style: BorderStyle.solid, width: 0.80),
                          ),
                          child: TextField(
                            controller: withdrawalController.enterAmount,
                            keyboardType: TextInputType.number,
                            cursorColor: ThemeColor.white,
                            style: TextStyle(color: ThemeColor.white, fontFamily: 'amidum', fontSize: 16),
                            decoration: InputDecoration(
                              hintText: "Enter amount to withdraw",
                              hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        Text(
                          "Withdrawal Method",
                          style: TextStyle(color: ThemeColor.white, fontFamily: 'amidum', fontSize: 16),
                        ).paddingOnly(bottom: 10),
                        Container(
                          width: Get.width,
                          padding: const EdgeInsets.symmetric(horizontal: 10.0),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15.0),
                            border: Border.all(color: ThemeColor.pink, style: BorderStyle.solid, width: 0.80),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: Obx(
                              () => DropdownButton(
                                items: withdrawalController.dropdownValues
                                    .map((value) => DropdownMenuItem(
                                          value: value,
                                          child: Text(value, overflow: TextOverflow.ellipsis),
                                        ))
                                    .toList(),
                                onChanged: (value) {
                                  withdrawalController.selectedValue.value = value.toString();
                                },
                                isExpanded: true,
                                dropdownColor: ThemeColor.blackback,
                                style: TextStyle(color: ThemeColor.white, fontFamily: 'amidum', fontSize: 16),
                                value: withdrawalController.selectedValue.value,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          height: 200,
                          alignment: Alignment.center,
                          child: TextField(
                            controller: withdrawalController.enterBankDetails,
                            maxLines: 8,
                            cursorColor: ThemeColor.white,
                            style: TextStyle(
                              fontFamily: 'amidum',
                              fontSize: 16,
                              color: ThemeColor.white,
                            ),
                            focusNode: commonFocusnode,
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: Colors.black,
                              hintText: withdrawalController.getHintText(),
                              hintStyle: TextStyle(
                                fontFamily: 'amidum',
                                fontSize: 16,
                                color: ThemeColor.white,
                              ),
                              disabledBorder:
                                  OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                              focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: ThemeColor.pink)),
                              enabledBorder:
                                  OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            ),
                          ),
                        ).paddingOnly(top: 30, bottom: 10),
                        Text(
                          "* If all the information provided is accurate, then your withdrawal request has been approved.",
                          style: TextStyle(
                            color: ThemeColor.red,
                            fontWeight: FontWeight.w400,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 40), // Replaced Spacer with fixed height for scrolling
                        GestureDetector(
                          onTap: () {
                            withdrawalController.withdrawal();
                          },
                          child: Container(
                            height: 60,
                            decoration: BoxDecoration(
                              color: ThemeColor.pink,
                              borderRadius: BorderRadius.circular(50),
                            ),
                            alignment: Alignment.center,
                            child: Obx(
                              () => withdrawalController.withdrawalLoading.value
                                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                                  : Text(
                                      "Submit",
                                      style: TextStyle(color: ThemeColor.white, fontFamily: 'abold', fontSize: 20),
                                    ),
                            ),
                          ),
                        ).paddingOnly(bottom: 30), // Extra bottom padding for safety
                      ],
                    ).paddingSymmetric(horizontal: 15, vertical: 10),
                  ),
          ),
        ),
      ),
    );
  }
}
