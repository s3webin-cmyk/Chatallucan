import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class RequestVerification extends StatefulWidget {
  const RequestVerification({Key? key}) : super(key: key);

  @override
  State<RequestVerification> createState() => _RequestVerificationState();
}

class _RequestVerificationState extends State<RequestVerification> {
  TextEditingController nameController = TextEditingController();
  File? documentImage;
  File? selfieImage;
  bool isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  Future pickImage(bool isDocument) async {
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        if (isDocument) {
          documentImage = File(pickedFile.path);
        } else {
          selfieImage = File(pickedFile.path);
        }
      });
    }
  }

  Future submitRequest() async {
    if (nameController.text.isEmpty) {
      Get.snackbar("Error", "Please enter your full name.");
      return;
    }
    if (documentImage == null || selfieImage == null) {
      Get.snackbar("Error", "Please upload both images.");
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse("${Constant.BASE_URL}verification"),
      );

      request.headers.addAll(AuthHeaders.headers());
      request.fields['userId'] = userID;
      request.fields['name'] = nameController.text;

      request.files.add(await http.MultipartFile.fromPath("documentImage", documentImage!.path));
      request.files.add(await http.MultipartFile.fromPath("selfieImage", selfieImage!.path));

      var response = await request.send();
      var responseData = await response.stream.bytesToString();

      if (!mounted) return;
      setState(() {
        isLoading = false;
      });

      final parsed = jsonDecode(responseData);
      if (response.statusCode == 200 && parsed is Map && parsed["status"] == true) {
        Get.back();
        Get.snackbar("Success", "Verification request submitted successfully.");
      } else {
        Get.snackbar("Error", (parsed is Map ? parsed["message"]?.toString() : null) ?? "Failed to submit request.");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      Get.snackbar("Error", "An error occurred.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColor.blackback,
      appBar: AppBar(
        backgroundColor: ThemeColor.blackback,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: ThemeColor.white),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Request Verification",
          style: TextStyle(color: ThemeColor.white, fontFamily: 'abold', fontSize: 20),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Apply for Live Stream access and a Blue Tick to show your authenticity.",
              style: TextStyle(color: ThemeColor.white.withOpacity(0.7), fontSize: 16),
            ),
            const SizedBox(height: 30),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: "Full Name",
                labelStyle: const TextStyle(color: ThemeColor.textGray),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: ThemeColor.white10)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: ThemeColor.pink)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 20),
            Text("Identity Document", style: TextStyle(fontFamily: 'abold', fontSize: 16)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => pickImage(true),
              child: Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: ThemeColor.blacklight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ThemeColor.white10, width: 1),
                  image: documentImage != null ? DecorationImage(image: FileImage(documentImage!), fit: BoxFit.cover) : null,
                ),
                child: documentImage == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.upload_file, size: 40, color: ThemeColor.pink),
                          SizedBox(height: 8),
                          Text("Upload Document", style: TextStyle(color: ThemeColor.textGray)),
                        ],
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 20),
            Text("Selfie with Document", style: TextStyle(fontFamily: 'abold', fontSize: 16)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => pickImage(false),
              child: Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: ThemeColor.blacklight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ThemeColor.white10, width: 1),
                  image: selfieImage != null ? DecorationImage(image: FileImage(selfieImage!), fit: BoxFit.cover) : null,
                ),
                child: selfieImage == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.camera_alt, size: 40, color: ThemeColor.pink),
                          SizedBox(height: 8),
                          Text("Upload Selfie", style: TextStyle(color: ThemeColor.textGray)),
                        ],
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isLoading ? null : submitRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThemeColor.pink,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: ThemeColor.pink)
                    : const Text("Submit Request", style: TextStyle(fontSize: 18, fontFamily: 'abold')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
