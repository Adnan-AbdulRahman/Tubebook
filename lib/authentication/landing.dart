import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';



import '../pages/homepage/homepage.dart';
import '../pages/homepage/hometab.dart';
import 'login.dart';


class LandingPage extends StatelessWidget {
  final Future<FirebaseApp> _initialization = Firebase.initializeApp();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(child: Text('Error: ${snapshot.error}')),
          );
        }

        if (snapshot.connectionState == ConnectionState.done) {
          return StreamBuilder<User?>(
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (context, streamSnapshot) {
              if (streamSnapshot.hasError) {
                return Center(child: Text('Error: ${streamSnapshot.error}'));
              }

              if (streamSnapshot.connectionState == ConnectionState.active) {
                User? _user = streamSnapshot.data;

                // If no user is logged in, go to login page
                if (_user == null) {
                  return LoginPage();
                } else {
                  // Check if user is the hardcoded admin
                  if (_user.email == "admin@gmail.com") {
                    return Container();
                  }

                  // Fetch role from Firestore
                  return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('users')
                        .doc(_user.uid)
                        .get(),
                    builder: (context, userSnapshot) {
                      if (userSnapshot.connectionState == ConnectionState.waiting) {
                        return Scaffold(
                          body: Center(child: CircularProgressIndicator()),
                        );
                      }

                      if (userSnapshot.hasError || !userSnapshot.hasData || !userSnapshot.data!.exists) {
                        return Scaffold(
                          body: Center(child: Text("User data not found")),
                        );
                      }

                      String role = userSnapshot.data!['role'] ?? 'Buyer';

                      if (role == "Buyer") {
                        return Hometab();
                      } else {
                        return Container();
                      }
                    },
                  );
                }
              }

              return Scaffold(
                body: Center(child: Text('Checking Authentication...')),
              );
            },
          );
        }

        return Scaffold(
          body: Center(child: Text('Loading Firebase...')),
        );
      },
    );
  }
}
