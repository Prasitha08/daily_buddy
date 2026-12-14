import 'package:flutter/material.dart';
import 'login_form_screen.dart';
import 'profile_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/notification_service.dart';
import 'notes_screen.dart';
import 'routine_calendar_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final Color skyBlue = const Color(0xFFAEE3F8);
  final Color lightBlue = const Color(0xFFE3F7FF);
  final String uid = FirebaseAuth.instance.currentUser!.uid;
  final String email = FirebaseAuth.instance.currentUser!.email!;

  DateTime selectedDate = DateTime.now();

  // null = show all categories
  String? selectedCategory;

  // Categories belong only to the currently logged-in user.
  final List<String> categories = [
    'Skincare',
    'Studies',
    'Projects',
    'Hair Care',
    'Diet',
    'Personal',
  ];

  // Tasks are loaded from Firebase for the logged-in user
  final List<Map<String, dynamic>> tasks = [];

  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  // ----------------------------------------------------------
  // DATE CHECK
  // ----------------------------------------------------------

  bool isSameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  // Stable across app launches (String.hashCode is not suitable for saved IDs).
  int notificationIdFor(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  // ----------------------------------------------------------
  // FILTER TASKS
  // ----------------------------------------------------------

  List<Map<String, dynamic>> get filteredTasks {
    return tasks.where((task) {
      final taskDate = task['date'] as DateTime;

      // Daily task OR exact date
      final dateMatches =
          task['daily'] == true ||
              isSameDate(taskDate, selectedDate);

      // Category filter
      final categoryMatches =
          selectedCategory == null ||
              task['category'] == selectedCategory;

      return dateMatches && categoryMatches;
    }).toList();
  }
// ----------------------------------------------------------
// ADD CATEGORY
// ----------------------------------------------------------

  void addCategory() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Add Category 🌸'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'Example: Exercise',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = controller.text.trim();

                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter category name'),
                    ),
                  );
                  return;
                }

                if (categories.contains(name)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Category already exists'),
                    ),
                  );
                  return;
                }

                try {
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(uid)
                      .collection('categories')
                      .doc(name)
                      .set({
                    'name': name,
                    'createdAt': FieldValue.serverTimestamp(),
                  });

                  if (!mounted) return;

                  setState(() {
                    categories.add(name);
                  });

                  Navigator.pop(dialogContext);

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Category added successfully ✅'),
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Firebase Error: $e'),
                    ),
                  );
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }
  // ----------------------------------------------------------
// ADD TASK
// ----------------------------------------------------------

  void addTask() {
    final titleController = TextEditingController();

    String selectedTaskCategory =
        selectedCategory ??
            (categories.isNotEmpty ? categories.first : '');

    TimeOfDay selectedTime = TimeOfDay.now();
    DateTime selectedTaskDate = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );

    bool daily = true;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),

              title: const Text(
                'Add New Work ✨',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),

              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // WORK NAME
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Work',
                        hintText: 'Example: Morning Skincare',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // CATEGORY
                    DropdownButtonFormField<String>(
                      initialValue: selectedTaskCategory.isNotEmpty
                          ? selectedTaskCategory
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                      ),
                      items: categories.map((category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedTaskCategory = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 10),

                    // DATE PICKER
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_month_rounded),
                      title: const Text('Date'),
                      subtitle: Text(
                        '${selectedTaskDate.day.toString().padLeft(2, '0')}/'
                            '${selectedTaskDate.month.toString().padLeft(2, '0')}/'
                            '${selectedTaskDate.year}',
                      ),
                      trailing: const Icon(Icons.edit_calendar_rounded),
                      onTap: () async {
                        final pickedDate = await showDatePicker(
                          context: context,
                          initialDate: selectedTaskDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          helpText: 'Choose work date',
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: Color(0xFFAEE3F8),
                                  onPrimary: Colors.black,
                                  surface: Colors.white,
                                  onSurface: Colors.black,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );

                        if (pickedDate != null) {
                          setDialogState(() {
                            selectedTaskDate = DateTime(
                              pickedDate.year,
                              pickedDate.month,
                              pickedDate.day,
                            );
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 4),

                    // TIME
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.access_time_rounded,
                      ),
                      title: const Text('Time'),
                      subtitle: Text(
                        selectedTime.format(context),
                      ),
                      onTap: () async {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                        );

                        if (time != null) {
                          setDialogState(() {
                            selectedTime = time;
                          });
                        }
                      },
                    ),

                    // DAILY SWITCH
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Repeat Daily',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Show this work every day',
                      ),
                      value: daily,
                      activeThumbColor: Colors.black,
                      onChanged: (value) {
                        setDialogState(() {
                          daily = value;
                        });
                      },
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: () async {
                    final title = titleController.text.trim();

                    if (title.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter a work name'),
                        ),
                      );
                      return;
                    }

                    if (selectedTaskCategory.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please add a category first'),
                        ),
                      );
                      return;
                    }

                    final newTask = {
                      'title': title,
                      'category': selectedTaskCategory,
                      'time': selectedTime.format(context),
                      'daily': daily,
                      'date': DateTime(
                        selectedTaskDate.year,
                        selectedTaskDate.month,
                        selectedTaskDate.day,
                      ),
                      'completed': false,
                    };

                    try {
                      // SAVE TASK TO FIREBASE
                      final taskId = await saveTaskToFirestore(newTask);
                      newTask['id'] = taskId;

                      // Ask permission while the Add Work screen is active.
                      final permissionGranted = await NotificationService.instance
                          .requestPermissions();
                      if (!permissionGranted) {
                        throw StateError(
                          'Notification permission is disabled. Please allow notifications for Daily Buddy in Android Settings.',
                        );
                      }

                      // SCHEDULE NOTIFICATION 🔔
                      final notificationId = notificationIdFor(taskId.toString());

                      if (daily) {
                        await NotificationService.instance
                            .scheduleDailyReminder(
                          id: notificationId,
                          title: title,
                          category: selectedTaskCategory,
                          hour: selectedTime.hour,
                          minute: selectedTime.minute,
                        );
                      } else {
                        final reminderDateTime = DateTime(
                          selectedTaskDate.year,
                          selectedTaskDate.month,
                          selectedTaskDate.day,
                          selectedTime.hour,
                          selectedTime.minute,
                        );

                        await NotificationService.instance.scheduleReminder(
                          id: notificationId,
                          title: title,
                          category: selectedTaskCategory,
                          dateTime: reminderDateTime,
                        );
                      }

                      // UPDATE UI
                      setState(() {
                        tasks.add(newTask);
                        selectedDate = selectedTaskDate;
                      });

                      Navigator.pop(dialogContext);

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Task saved successfully! ✅'),
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error saving task: $e'),
                        ),
                      );
                    }
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }
// ----------------------------------------------------------
// SAVE TASK TO FIRESTORE
// ----------------------------------------------------------

  Future<String> saveTaskToFirestore(
      Map<String, dynamic> task) async {
    final docRef = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tasks')
        .add({
      'title': task['title'],
      'category': task['category'],
      'time': task['time'],
      'daily': task['daily'],
      'date': Timestamp.fromDate(task['date']),
      'completed': task['completed'],
      'createdAt': FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }
  Future<void> toggleTaskCompletion(
      Map<String, dynamic> task) async {
    final newCompleted = task['completed'] != true;

    setState(() {
      task['completed'] = newCompleted;
    });

    try {
      final taskId = task['id'];
      if (taskId == null) throw Exception('Task ID not found');

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tasks')
          .doc(taskId)
          .update({'completed': newCompleted});
    } catch (e) {
      setState(() {
        task['completed'] = !newCompleted;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update task: $e')),
      );
    }
  }

  // ----------------------------------------------------------
  // DELETE TASK
  // ----------------------------------------------------------

  Future<void> deleteTask(Map<String, dynamic> task) async {
    final taskId = task['id'];

    try {
      if (taskId != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('tasks')
            .doc(taskId)
            .delete();
      }

      if (!mounted) return;
      setState(() => tasks.remove(task));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task deleted successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete task: $e')),
      );
    }
  }

  Future<void> renameTask(Map<String, dynamic> task) async {
    final controller = TextEditingController(text: task['title']);

    final newTitle = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Task'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Task name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (newTitle == null || newTitle.isEmpty) return;

    try {
      final taskId = task['id'];
      if (taskId == null) throw Exception('Task ID not found');

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tasks')
          .doc(taskId)
          .update({'title': newTitle});

      if (!mounted) return;
      setState(() => task['title'] = newTitle);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to rename task: $e')),
      );
    }
  }

  // ----------------------------------------------------------
  // CATEGORY ICON
  // ----------------------------------------------------------

  IconData getCategoryIcon(String category) {
    switch (category) {
      case 'Skincare':
        return Icons.spa_outlined;

      case 'Studies':
        return Icons.menu_book_outlined;

      case 'Projects':
        return Icons.work_outline;

      case 'Hair Care':
        return Icons.face_retouching_natural;

      case 'Diet':
        return Icons.restaurant_outlined;

      case 'Personal':
        return Icons.favorite_border;

      case 'Exercise':
        return Icons.sports_gymnastics_outlined;

      default:
        return Icons.category_outlined;
    }
  }

  // ----------------------------------------------------------
  // DATE FORMAT
  // ----------------------------------------------------------

  String get formattedDate {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${selectedDate.day} '
        '${months[selectedDate.month - 1]} '
        '${selectedDate.year}';
  }

  // ----------------------------------------------------------
  // DRAWER
  // ----------------------------------------------------------

  Widget buildDrawer() {
    return Drawer(
      backgroundColor: Colors.white,

      child: SafeArea(
        child: Column(
          children: [

            // 👤 PROFILE SECTION
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('profile')
                  .doc('info')
                  .snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data()
                as Map<String, dynamic>?;

                final name = data?['name'] ??
                    FirebaseAuth.instance.currentUser?.displayName ??
                    'User';

                final photoUrl = data?['photoUrl'];

                return GestureDetector(
                  onTap: () {
                    Navigator.pop(context);

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProfileScreen(),
                      ),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: skyBlue,
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(30),
                        bottomRight: Radius.circular(30),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: Colors.white,
                          backgroundImage: photoUrl != null &&
                              photoUrl.toString().isNotEmpty
                              ? NetworkImage(photoUrl)
                              : null,
                          child: photoUrl == null ||
                              photoUrl.toString().isEmpty
                              ? const Icon(
                            Icons.person_rounded,
                            size: 35,
                            color: Colors.black,
                          )
                              : null,
                        ),

                        const SizedBox(width: 15),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hello 👋',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.black54,
                                ),
                              ),

                              const SizedBox(height: 4),

                              Text(
                                name.toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 4),

                              const Text(
                                'View Profile',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 17,
                          color: Colors.black54,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 15),

            // ALL
            ListTile(
              selected: selectedCategory == null,

              selectedTileColor: lightBlue,

              leading: const Icon(
                Icons.dashboard_outlined,
              ),

              title: const Text(
                'My Dashboard',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),

              onTap: () {
                setState(() {
                  selectedCategory = null;
                });

                Navigator.pop(context);
              },
            ),

            // CATEGORIES
            // CATEGORIES
            Expanded(
              child: ListView.builder(
                itemCount: categories.length,

                itemBuilder: (context, index) {
                  final category = categories[index];

                  return ListTile(
                    selected: selectedCategory == category,

                    selectedTileColor: lightBlue,

                    leading: Icon(
                      getCategoryIcon(category),
                    ),

                    title: Text(
                      category,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    // 🗑️ DELETE CATEGORY
                    trailing: IconButton(
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 21,
                      ),

                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (dialogContext) {
                            return AlertDialog(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),

                              title: Text(
                                'Delete Category?',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              content: Text(
                                'Are you sure you want to delete "$category"?',
                              ),

                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(dialogContext);
                                  },

                                  child: Text(
                                    'Cancel',
                                    style: TextStyle(
                                      color: Colors.black,
                                    ),
                                  ),
                                ),

                                ElevatedButton(
                                  onPressed: () async {
                                    try {
                                      await FirebaseFirestore.instance
                                          .collection('users')
                                          .doc(uid)
                                          .collection('categories')
                                          .doc(category)
                                          .delete();

                                      final relatedTasks = tasks.where(
                                            (task) => task['category'] == category,
                                      ).toList();

                                      for (final task in relatedTasks) {
                                        final taskId = task['id'];

                                        if (taskId != null) {
                                          await FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(uid)
                                              .collection('tasks')
                                              .doc(taskId.toString())
                                              .delete();

                                          final notificationId =
                                          notificationIdFor(taskId.toString());

                                          await NotificationService.instance
                                              .cancelReminder(notificationId);
                                        }
                                      }

                                      if (!mounted) return;

                                      setState(() {
                                        categories.remove(category);

                                        if (selectedCategory == category) {
                                          selectedCategory = null;
                                        }

                                        tasks.removeWhere(
                                              (task) => task['category'] == category,
                                        );
                                      });

                                      Navigator.pop(dialogContext);

                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Category deleted successfully ✅',
                                          ),
                                        ),
                                      );
                                    } catch (e) {
                                      if (!mounted) return;

                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Delete failed: $e'),
                                        ),
                                      );
                                    }
                                  },

                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.black,
                                    foregroundColor: Colors.white,

                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(20),
                                    ),
                                  ),

                                  child: Text('Delete'),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),

                    onTap: () {
                      setState(() {
                        selectedCategory = category;
                      });

                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),

            // ADD CATEGORY
            Padding(
              padding: const EdgeInsets.all(20),

              child: SizedBox(
                width: double.infinity,
                height: 50,

                child: OutlinedButton.icon(
                  onPressed: addCategory,

                  icon: const Icon(Icons.add),

                  label: const Text(
                    'Add Category',
                  ),

                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black,

                    side: const BorderSide(
                      color: Colors.black,
                    ),

                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(25),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // DASHBOARD
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: skyBlue,
      drawer: buildDrawer(),

      appBar: AppBar(
        backgroundColor: skyBlue,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        centerTitle: true,

        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.menu_book_rounded, color: Colors.black),
            const SizedBox(width: 8),
            Text(
              selectedCategory ?? 'My Diary',
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        actions: [
          IconButton(
            icon: const Icon(Icons.note_alt_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotesScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Calendar',
            icon: const Icon(
              Icons.calendar_month_rounded,
              color: Colors.black,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const RoutineCalendarScreen(tasks: [],),
                ),
              );
            },
          ),
        ],
      ),

      body: _homeDashboard(),

      floatingActionButton: FloatingActionButton(
        onPressed: addTask,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        child: const Icon(Icons.add),
      ),
    );
  }

  // ----------------------------------------------------------
  // PHASE 5 - HOME DASHBOARD
  // ----------------------------------------------------------

  Widget _homeDashboard() {
    final visibleTasks = filteredTasks;

    final completedTasks = visibleTasks
        .where((task) => task['completed'] == true)
        .length;

    final totalTasks = visibleTasks.length;

    final progress =
    totalTasks == 0 ? 0.0 : completedTasks / totalTasks;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white,
                    lightBlue,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greeting(),
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Your day,\nyour way. 🌸',
                              style: TextStyle(
                                fontSize: 27,
                                height: 1.1,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 65,
                        height: 65,
                        decoration: BoxDecoration(
                          color: skyBlue,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.menu_book_rounded,
                          size: 36,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: lightBlue,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: skyBlue.withValues(alpha: 0.7),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          "Today's Progress",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 13,
                      backgroundColor: Colors.white,
                      valueColor:
                      const AlwaysStoppedAnimation(Colors.black),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    totalTasks == 0
                        ? 'No tasks added yet ✨'
                        : '$completedTasks of $totalTasks tasks completed',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(22, 20, 22, 12),
            child: Text(
              'My Routines',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          SizedBox(
            height: 135,
            child: categories.isEmpty
                ? const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22),
              child: Text(
                'Add your first category ✨',
                style: TextStyle(color: Colors.black54),
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];

                final categoryTasks = tasks.where((task) {
                  final taskDate = task['date'] as DateTime;
                  return task['category'] == category &&
                      (task['daily'] == true ||
                          isSameDate(taskDate, selectedDate));
                }).toList();

                final completed = categoryTasks
                    .where((task) => task['completed'] == true)
                    .length;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedCategory = category;
                    });
                  },
                  child: Container(
                    width: 145,
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: skyBlue.withValues(alpha: 0.45),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 43,
                          height: 43,
                          decoration: BoxDecoration(
                            color: skyBlue,
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                          child: Icon(
                            getCategoryIcon(category),
                            color: Colors.black,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$completed / ${categoryTasks.length} done',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(22, 25, 22, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    "Today's Tasks",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '$totalTasks tasks',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),

          if (visibleTasks.isEmpty)
            Padding(
              padding: const EdgeInsets.all(22),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 35),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.white, lightBlue],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 45,
                      color: Colors.black26,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Your day is clear ✨',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Add something to your diary',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              itemCount: visibleTasks.length,
              itemBuilder: (context, index) {
                return _beautifulTaskCard(visibleTasks[index]);
              },
            ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;

    if (hour < 12) return 'Good Morning ☀️';
    if (hour < 17) return 'Good Afternoon 🌤️';
    if (hour < 21) return 'Good Evening 🌷';
    return 'Good Night 🌙';
  }

  Widget _beautifulTaskCard(Map<String, dynamic> task) {
    final completed = task['completed'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () async {
              await toggleTaskCompletion(task);
            },
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: completed ? Colors.black : skyBlue,
                shape: BoxShape.circle,
              ),
              child: Icon(
                completed
                    ? Icons.check
                    : Icons.circle_outlined,
                size: 20,
                color: completed ? Colors.white : Colors.black,
              ),
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task['title'],
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    decoration: completed
                        ? TextDecoration.lineThrough
                        : null,
                    color: completed
                        ? Colors.black45
                        : Colors.black,
                  ),
                ),

                const SizedBox(height: 6),

                Row(
                  children: [
                    Icon(
                      getCategoryIcon(task['category']),
                      size: 15,
                      color: Colors.black54,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        task['category'],
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.access_time_rounded,
                      size: 15,
                      color: Colors.black54,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      task['time'],
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (task['daily'] == true)
            const Icon(
              Icons.repeat_rounded,
              size: 19,
              color: Colors.black45,
            ),

          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'rename') {
                await renameTask(task);
              } else if (value == 'delete') {
                await deleteTask(task);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'rename',
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Rename'),
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline, color: Colors.red),
                  title: Text('Delete'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

// ----------------------------------------------------------
// LOAD CATEGORIES & TASKS FROM FIREBASE
// ----------------------------------------------------------

  Future<void> loadUserData() async {
    final categoriesSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('categories')
        .get();

    final tasksSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tasks')
        .get();

    final loadedCategories = categoriesSnapshot.docs.map((doc) {
      return doc.data()['name'] as String;
    }).toList();

    final loadedTasks = tasksSnapshot.docs.map((doc) {
      final data = doc.data();

      return {
        'id': doc.id,
        'title': data['title'],
        'category': data['category'],
        'time': data['time'],
        'daily': data['daily'],
        'date': (data['date'] as Timestamp).toDate(),
        'completed': data['completed'] ?? false,
      };
    }).toList();

    if (!mounted) return;

    setState(() {
      categories
        ..addAll(loadedCategories.where((category) => !categories.contains(category)));

      tasks
        ..clear()
        ..addAll(loadedTasks);
    });
  }
}
