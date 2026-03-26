import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pet_alert/Screens/owner_login_page.dart';
import 'package:pet_alert/service/log_file_manager.dart';

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});   // public constructor should have constructor with key parameter

  AdminPanelState createState() => AdminPanelState();
}

class AdminPanelState extends State<AdminPanel> {
  final TextEditingController? titleInputField = TextEditingController();
  final TextEditingController? messageBodyInputField = TextEditingController();
  final TextEditingController? imageUrlInputField = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  List<BroadcastModel> _broadcastHistory = [];
  bool _historyLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchBroadcastHistory();
  }

  final Dio dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        "Content-Type": "application/json",
      },
    ),
  )..interceptors.addAll([
    LogInterceptor(
      responseBody: true,
      error: true,
    )
  ]);

  Future<void> _broadCastMessage() async {
  if (!(_formKey.currentState?.validate() ?? false)) return;
  setState(() {
    _isLoading = true;
  });
  final title = titleInputField?.text.trim();
  final body = messageBodyInputField?.text.trim();
  final imageUrl = imageUrlInputField?.text.trim();
  
  try{
    dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      error: true
    ));
    final Response response = await dio.post(
        "https://m-techinnovations.co.in:8081/api/notifications/send-to-allN",
        data: {
          "title": title,
          "body": body,
          if(imageUrl!.isNotEmpty) "image": imageUrl else "image": ''
        }
    );
    if (response.statusCode == 200) {
      // 1️⃣ Save broadcast details in history API
      await _saveNotification(title.toString(), body.toString(), imageUrl.toString());

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Broadcast sent successfully")),
      );

      // Clear fields
      titleInputField!.clear();
      messageBodyInputField!.clear();
      imageUrlInputField!.clear();

      // 2️⃣ Refresh history list
      await _fetchBroadcastHistory();
    }
    else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to send broadcast")),
      );
    }
  } on DioException catch (e) {
    _handleDioError(e);
  }
  catch(e){
    print('Broadcast message error: $e');
    LogFileManager.writeLog('Broadcast message error: $e');
  } finally {
    setState(() {
      _isLoading = false;
    });
  }

}

  Future<void> _saveNotification(String title, String body, String imageUrl) async {
    try {
      final String key = DateTime.now().millisecondsSinceEpoch.toString();
      final String formattedDate = DateFormat("dd/MM/yyyy HH:mm:ss").format(DateTime.now());

      final response = await dio.post(
        "https://m-techinnovations.co.in/AnimalTagAPI/API/BroadcastNotification",
        data: {
          "title": title,
          "body": body,
          "image": imageUrl.isNotEmpty ? imageUrl : "",
          "key": key,
          "ImageDate": formattedDate,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("Notification saved successfully");
      } else {
        print("Failed to save notification");
      }
    } on DioException catch (e) {
      print("Save notification error: ${e.response?.data}");
    } catch (e) {
      print("Unexpected error: $e");
    }
  }

  Future<void> _fetchBroadcastHistory() async {
    setState(() {
      _historyLoading = true;
    });

    try {
      final response = await dio.post(
        "https://m-techinnovations.co.in/AnimalTagAPI/API/BroadcastNotificationInfo",
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        List data = response.data;

        _broadcastHistory =
            data.map((e) => BroadcastModel.fromJson(e)).toList();

        setState(() {});
      }
    } catch (e) {
      print("History fetch error: $e");
    } finally {
      setState(() {
        _historyLoading = false;
      });
    }
  }

  void _handleDioError(DioException e) {
    String message = "Something went wrong";

    if (e.type == DioExceptionType.connectionTimeout) {
      message = "Connection timeout — server not reachable";
    } else if (e.type == DioExceptionType.receiveTimeout) {
      message = "Server response timeout";
    } else if (e.type == DioExceptionType.connectionError) {
      message = "No internet connection";
    } else if (e.response != null) {
      message = "Server error: ${e.response?.statusCode}";
    }

    print("Dio Error: ${e.message}");

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.lightBlueAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => OwnerLoginPage()),
            );
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text("Admin Control Panel",
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchBroadcastHistory,
        child: ListView(
          children: [
            SendBroadCastMessageCard(),
            _buildHistorySection(),
          ],
        ),
      ),
    );
  }

  Widget SendBroadCastMessageCard() {
    return Container(
      margin: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            spreadRadius: 2,
          )
        ],
      ),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Send Broadcast",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                _modernTextField(
                  controller: titleInputField!,
                  hint: "Notification Title",
                  validator: _validateTitle,
                ),

                const SizedBox(height: 8),

                _modernTextField(
                  controller: messageBodyInputField!,
                  hint: "Notification Body",
                  validator: _validateBody,
                  maxLines: 3,
                ),

                const SizedBox(height: 8),

                _modernTextField(
                  controller: imageUrlInputField!,
                  hint: "Image URL (Optional)",
                ),

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _broadCastMessage,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      backgroundColor: const Color(0xFF2C5364),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : const Text(
                      "Send To All Users",
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modernTextField({
    required TextEditingController controller,
    required String hint,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      maxLines: maxLines,
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFFF1F3F6),
        hintText: hint,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFF2C5364),
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildHistorySection() {
    if (_historyLoading) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_broadcastHistory.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Text(
          "No broadcast history found",
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
      );
    }

    return ListView.builder(
      itemCount: _broadcastHistory.length + 1,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        // First item = Header
        if (index == 0) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Text(
              "Notification History",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          );
        }

        final item = _broadcastHistory[index - 1];

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                spreadRadius: 1,
              )
            ],
          ),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.body,
                    style: const TextStyle(color: Colors.black87),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item.imageDate,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildImageSection(item.image),

                  Divider()
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildImageSection(String imageUrl) {
    if (imageUrl.isEmpty ||
        Uri.tryParse(imageUrl)?.hasAbsolutePath != true) {
      return const Text(
        "No image available",
        style: TextStyle(color: Colors.grey),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        imageUrl,
        height: 200,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              "Image failed to load",
              style: TextStyle(color: Colors.grey),
            ),
          );
        },
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Padding(
            padding: EdgeInsets.all(10),
            child: Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      ),
    );
  }

  String? _validateTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Title must not be empty";
    }
    return null; // ✅ VERY IMPORTANT
  }

  String? _validateBody(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Body must not be empty";
    }
    return null; // ✅ VERY IMPORTANT
  }

}



class BroadcastModel {
  final int broadcastID;
  final String title;
  final String body;
  final String image;
  final String key;
  final String imageDate;

  BroadcastModel({
    required this.broadcastID,
    required this.title,
    required this.body,
    required this.image,
    required this.key,
    required this.imageDate,
  });

  factory BroadcastModel.fromJson(Map<String, dynamic> json) {
    return BroadcastModel(
      broadcastID: json['BroadcastID'],
      title: json['Title'] ?? '',
      body: json['Body'] ?? '',
      image: json['image'] ?? '',
      key: json['Key'] ?? '',
      imageDate: json['ImageDate'] ?? '',
    );
  }
}