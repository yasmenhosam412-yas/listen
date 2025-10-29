import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:liste/core/utils/app_colors.dart';

class Toasts {

 static void displayToast(String text, {Color? backGround}) {
    Fluttertoast.showToast(msg: text,
        fontSize: 16,
        toastLength: Toast.LENGTH_SHORT,
        textColor: Colors.white,
        backgroundColor: backGround ?? AppColors.primary2);
  }

}