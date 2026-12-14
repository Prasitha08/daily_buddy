import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  User? user = FirebaseAuth.instance.currentUser;

  bool isUploading = false;
  String? profileImagePath;

  @override
  void initState() {
    super.initState();
    loadProfilePicture();
  }

  // ----------------------------------------------------------
  // LOAD SAVED PROFILE PICTURE
  // ----------------------------------------------------------

  Future<void> loadProfilePicture() async {
    final prefs = await SharedPreferences.getInstance();

    final savedPath = prefs.getString('profileImagePath');

    if (savedPath != null && File(savedPath).existsSync()) {
      if (!mounted) return;

      setState(() {
        profileImagePath = savedPath;
      });
    }
  }

  // ----------------------------------------------------------
  // PICK PROFILE PICTURE
  // ----------------------------------------------------------

  Future<void> uploadProfilePicture() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) return;

    final ImagePicker picker = ImagePicker();

    final XFile? pickedImage = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );

    if (pickedImage == null) return;

    setState(() {
      isUploading = true;
    });

    try {
      final Directory appDirectory =
      await getApplicationDocumentsDirectory();

      final String fileName =
          'profile_${currentUser.uid}.jpg';

      final String savedPath =
          '${appDirectory.path}/$fileName';

      // Copy selected image into app's local storage
      final File imageFile = File(pickedImage.path);

      await imageFile.copy(savedPath);

      // Save path locally
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(
        'profileImagePath',
        savedPath,
      );

      if (!mounted) return;

      setState(() {
        profileImagePath = savedPath;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Profile picture updated successfully! 🎉',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to update profile picture: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isUploading = false;
        });
      }
    }
  }

  // ----------------------------------------------------------
  // LOGOUT
  // ----------------------------------------------------------

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pop(context);
  }

  // ----------------------------------------------------------
  // BUILD
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final String name =
        user?.displayName ?? 'Your Name';

    final String email =
        user?.email ?? 'No email';

    return Scaffold(
      backgroundColor: const Color(0xFFAEE3F8),

      appBar: AppBar(
        title: const Text(
          'My Profile 👤',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        backgroundColor:
        const Color(0xFFAEE3F8),

        elevation: 0,
      ),

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: Container(
            width: double.infinity,

            padding: const EdgeInsets.all(28),

            decoration: BoxDecoration(
              color: Colors.white,

              borderRadius:
              BorderRadius.circular(28),
            ),

            child: Column(
              children: [

                // ------------------------------------------------
                // PROFILE IMAGE
                // ------------------------------------------------

                Stack(
                  alignment: Alignment.bottomRight,

                  children: [

                    CircleAvatar(
                      radius: 65,

                      backgroundColor:
                      const Color(0xFFE3F7FF),

                      backgroundImage:
                      profileImagePath != null
                          ? FileImage(
                        File(profileImagePath!),
                      )
                          : null,

                      child:
                      profileImagePath == null
                          ? const Icon(
                        Icons.person,
                        size: 70,
                        color: Colors.black54,
                      )
                          : null,
                    ),

                    GestureDetector(
                      onTap: isUploading
                          ? null
                          : uploadProfilePicture,

                      child: Container(
                        padding:
                        const EdgeInsets.all(10),

                        decoration:
                        const BoxDecoration(
                          color: Colors.black,
                          shape: BoxShape.circle,
                        ),

                        child: isUploading
                            ? const SizedBox(
                          width: 20,
                          height: 20,

                          child:
                          CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                            : const Icon(
                          Icons.camera_alt,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // ------------------------------------------------
                // NAME
                // ------------------------------------------------

                Text(
                  name,

                  textAlign:
                  TextAlign.center,

                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                // ------------------------------------------------
                // EMAIL
                // ------------------------------------------------

                Text(
                  email,

                  textAlign:
                  TextAlign.center,

                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 15,
                  ),
                ),

                const SizedBox(height: 35),

                // ------------------------------------------------
                // CHANGE PROFILE PICTURE
                // ------------------------------------------------

                SizedBox(
                  width: double.infinity,
                  height: 52,

                  child: OutlinedButton.icon(
                    onPressed: isUploading
                        ? null
                        : uploadProfilePicture,

                    icon: const Icon(
                      Icons.photo_library,
                    ),

                    label: const Text(
                      'Change Profile Picture',
                    ),

                    style:
                    OutlinedButton.styleFrom(
                      foregroundColor:
                      Colors.black,

                      side: const BorderSide(
                        color: Colors.black,
                      ),

                      shape:
                      RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(
                          25,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // ------------------------------------------------
                // LOGOUT
                // ------------------------------------------------

                SizedBox(
                  width: double.infinity,
                  height: 52,

                  child: ElevatedButton.icon(
                    onPressed: logout,

                    icon: const Icon(
                      Icons.logout,
                    ),

                    label: const Text(
                      'Logout',
                    ),

                    style:
                    ElevatedButton.styleFrom(
                      backgroundColor:
                      Colors.black,

                      foregroundColor:
                      Colors.white,

                      shape:
                      RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(
                          25,
                        ),
                      ),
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
}