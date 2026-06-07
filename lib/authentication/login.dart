import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import 'package:tubebook/authentication/register.dart';
import 'package:tubebook/pages/homepage/hometab.dart';
import '../pages/homepage/homepage.dart';
import '../widgets/constant.dart';
import '../widgets/custom button.dart';
import '../widgets/custom input.dart';

class LoginPage extends StatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _loginFormLoading = false;
  String _loginEmail = '';
  String _loginPassword = '';

  late FocusNode _passwordFocusNode;
  late FocusNode _emailFocusNode;

  @override
  void initState() {
    _passwordFocusNode = FocusNode();
    _emailFocusNode = FocusNode();
    super.initState();
  }

  @override
  void dispose() {
    _passwordFocusNode.dispose();
    _emailFocusNode.dispose();
    super.dispose();
  }

  Future<void> _alertDialogBuilder(String error) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text('Login Error', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text(error),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Close', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  /// 🧩 Login Logic — Only Seller role supported
  Future<void> _loginAccount() async {
    try {
      // 🔐 Firebase login
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: _loginEmail, password: _loginPassword);

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .get();

      if (!userDoc.exists) {
        _alertDialogBuilder("User data not found.");
        return;
      }

      // 🔹 Only Seller allowed
      String role = userDoc['role'] ?? 'Buyer';
      if (role != "Buyer") {
        _alertDialogBuilder("Only sellers can log in to this app.");
        await FirebaseAuth.instance.signOut();
        return;
      }

      // ✅ Navigate to seller homepage
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => Hometab()), // TODO: Replace with your Seller Homepage
      );

    } on FirebaseAuthException catch (e) {
      _alertDialogBuilder(e.message ?? 'Login failed');
    } catch (e) {
      _alertDialogBuilder(e.toString());
    }
  }

  void _submitForm() async {
    setState(() => _loginFormLoading = true);
    await _loginAccount();
    setState(() => _loginFormLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, deviceType) {
        return Scaffold(
          backgroundColor: Colors.white,
          body: Padding(
            padding: const EdgeInsets.all(8.0),
            child: SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    /// Header Section
                    Container(
                      height: 28.h,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.blueAccent, Color(0xFF1565C0)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(30),
                          bottomRight: Radius.circular(30),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.store_rounded, color: Colors.white, size: 50.sp),
                          SizedBox(height: 1.h),
                          Text(
                            "Buyer Login",
                            style: TextStyle(
                              fontSize: 20.sp,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            "Welcome back, please log in",
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),

                    /// Form Section
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          CustomInput(
                            hintText: 'Email Address',
                            onChanged: (value) => _loginEmail = value,
                            textInputAction: TextInputAction.next,
                            isPasswordField: false,
                            onSubmitted: (_) => FocusScope.of(context).requestFocus(_passwordFocusNode),
                            focusNode: _emailFocusNode,
                          ),
                          SizedBox(height: 1.h),
                          CustomInput(
                            hintText: 'Password',
                            onChanged: (value) => _loginPassword = value,
                            isPasswordField: true,
                            focusNode: _passwordFocusNode,
                            onSubmitted: (_) => _submitForm(),
                            textInputAction: TextInputAction.done,
                          ),
                          SizedBox(height: 2.h),

                          GestureDetector(
                            onTap: _submitForm,
                            child: CustomBtn(
                              text: 'Login',
                              outlineBtn: false,
                              isLoading: _loginFormLoading,
                              color: Colors.blueAccent,
                            ),
                          ),
                          SizedBox(height: 2.h),

                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const RegisterPage()),
                              );
                            },
                            child: CustomBtn(
                              text: 'Create New Account',
                              outlineBtn: true,
                              isLoading: false,
                              color: Colors.blueAccent,
                            ),
                          ),
                          SizedBox(height: 3.h),

                          GestureDetector(
                            onTap: () {
                              // TODO: Add password reset navigation
                            },
                            child: Text(
                              'Forgot your password?',
                              style: TextStyle(
                                color: Colors.blueAccent,
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
