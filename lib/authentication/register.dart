import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../pages/homepage/homepage.dart';
import '../pages/homepage/hometab.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  // Profile image
  File? _profileImage;

  // Common fields
  String _fullName = '';
  String _email = '';
  String _password = '';
  String _phone = '';
  String _gender = 'Male';
  String _role = 'Buyer';
  DateTime? _dob;


  bool _obscurePassword = true;
  bool _isLoading = false;

  final _nameFocusNode = FocusNode();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();
  final _phoneFocusNode = FocusNode();

  /// 📸 Pick image
  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(source: source);
    if (picked != null) {
      setState(() => _profileImage = File(picked.path));
    }
  }

  /// 📝 Register function
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your date of birth.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // 🔐 Create user in Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: _email, password: _password);
      String uid = userCredential.user!.uid;

      // 🔔 Get FCM token BEFORE creating the Firestore document
      final token = await FirebaseMessaging.instance.getToken();
      print("✅ FCM Token for user: $token");

      // ☁️ Upload profile image
      String profileImageUrl = "https://via.placeholder.com/150";
      if (_profileImage != null) {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child("profile_images")
            .child("$uid.jpg");
        await storageRef.putFile(_profileImage!);
        profileImageUrl = await storageRef.getDownloadURL();
      }

      // 📝 Save Firestore data (includes FCM token now)
      final userDocRef = FirebaseFirestore.instance.collection('users').doc(uid);
      await userDocRef.set({
        'fullName': _fullName,
        'email': _email,
        'phone': _phone,
        'gender': _gender,
        'dob': _dob,
        'role': _role,
        'createdAt': Timestamp.now(),
        'uid': uid,
        'profileImage': profileImageUrl,
        'fcmToken': token, // ✅ included here
        'notificationEnabled': true,

        'verificationStatus': 'yes',
        'isOnline': true,
        'earnings': 0,

      });

      final userSnapshot = await userDocRef.get();

      if (userSnapshot.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration successful!')),
        );

        // ✅ Navigate based on role
        if (_role == "Buyer") {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => Hometab()),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => Text('ddddddd')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error syncing data, please try again')),
        );
      }
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Registration failed')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// 🔹 Reusable TextField builder
  Widget _buildTextField(
      String label,
      IconData icon,
      Function(String) onChanged,
      FocusNode focusNode,
      FocusNode? nextFocus, {
        TextInputType inputType = TextInputType.text,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        keyboardType: inputType,
        focusNode: focusNode,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.indigo),
          filled: true,
          fillColor: Colors.indigo.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
        onChanged: onChanged,
        textInputAction:
        nextFocus != null ? TextInputAction.next : TextInputAction.done,
        onFieldSubmitted: (_) {
          if (nextFocus != null) FocusScope.of(context).requestFocus(nextFocus);
        },
        validator: (value) =>
        value == null || value.isEmpty ? 'Enter $label' : null,
      ),
    );
  }

  Widget _buildPasswordField() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        obscureText: _obscurePassword,
        focusNode: _passwordFocusNode,
        decoration: InputDecoration(
          labelText: 'Password',
          prefixIcon: const Icon(Icons.lock, color: Colors.indigo),
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword ? Icons.visibility : Icons.visibility_off,
              color: Colors.grey,
            ),
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),
          filled: true,
          fillColor: Colors.indigo.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
        onChanged: (val) => _password = val,
        validator: (value) {
          if (value == null || value.isEmpty) return 'Enter password';
          if (value.length < 6) return 'Password must be at least 6 characters';
          return null;
        },
      ),
    );
  }

  Widget _buildDropdown(String label, String currentValue,
      List<String> options, Function(String) onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: DropdownButtonFormField<String>(
        value: currentValue,
        items: options
            .map((opt) => DropdownMenuItem(
          value: opt,
          child: Text(opt),
        ))
            .toList(),
        onChanged: (val) => setState(() => onChanged(val!)),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.arrow_drop_down, color: Colors.indigo),
          filled: true,
          fillColor: Colors.indigo.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildDatePicker() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: InkWell(
        onTap: () async {
          DateTime? picked = await showDatePicker(
            context: context,
            initialDate: DateTime(2000),
            firstDate: DateTime(1950),
            lastDate: DateTime.now(),
          );
          if (picked != null) {
            setState(() => _dob = picked);
          }
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Date of Birth',
            prefixIcon: const Icon(Icons.calendar_today, color: Colors.indigo),
            filled: true,
            fillColor: Colors.indigo.shade50,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
          child: Text(
            _dob == null
                ? "Select date"
                : "${_dob!.day}/${_dob!.month}/${_dob!.year}",
            style: TextStyle(
              color: _dob == null ? Colors.grey : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameFocusNode.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _phoneFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.indigo,
        title: const Text('Create Account',
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            // 👤 Profile image picker
            Stack(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.indigo.shade100,
                  backgroundImage:
                  _profileImage != null ? FileImage(_profileImage!) : null,
                  child: _profileImage == null
                      ? const Icon(Icons.person,
                      size: 50, color: Colors.indigo)
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: PopupMenuButton<ImageSource>(
                    icon: const Icon(Icons.camera_alt,
                        color: Colors.indigo, size: 30),
                    onSelected: (source) => _pickImage(source),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: ImageSource.camera,
                        child: Text("Take Photo"),
                      ),
                      const PopupMenuItem(
                        value: ImageSource.gallery,
                        child: Text("Choose from Gallery"),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text("Join our community",
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Colors.indigo)),
            const SizedBox(height: 20),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              elevation: 5,
              shadowColor: Colors.indigo.withOpacity(0.2),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildTextField('Full Name', Icons.person,
                              (val) => _fullName = val, _nameFocusNode, _emailFocusNode),
                      _buildTextField(
                        'Email',
                        Icons.email,
                            (val) => _email = val,
                        _emailFocusNode,
                        _passwordFocusNode,
                        inputType: TextInputType.emailAddress,
                      ),
                      _buildPasswordField(),
                      _buildTextField('Phone Number', Icons.phone,
                              (val) => _phone = val, _phoneFocusNode, null,
                          inputType: TextInputType.phone),
                      _buildDropdown('Gender', _gender, ['Male', 'Female'],
                              (val) => _gender = val),
                      _buildDatePicker(),

                      const SizedBox(height: 20),
                      _isLoading
                          ? const CircularProgressIndicator()
                          : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigo,
                            padding: const EdgeInsets.symmetric(
                                vertical: 15, horizontal: 20),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _register,
                          child: const Text(
                            "Register",
                            style: TextStyle(
                                fontSize: 18,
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
          ],
        ),
      ),
    );
  }
}
