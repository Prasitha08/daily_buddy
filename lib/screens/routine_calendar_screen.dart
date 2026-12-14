
import 'package:flutter/material.dart';

class RoutineCalendarScreen extends StatefulWidget {
  final List<Map<String, dynamic>> tasks;

  const RoutineCalendarScreen({
    super.key,
    required this.tasks,
  });

  @override
  State<RoutineCalendarScreen> createState() =>
      _RoutineCalendarScreenState();
}

class _RoutineCalendarScreenState
    extends State<RoutineCalendarScreen> {
  final Color skyBlue = const Color(0xFFAEE3F8);
  final Color lightBlue = const Color(0xFFE3F7FF);

  late DateTime selectedDate;
  late DateTime displayedMonth;

  @override
  void initState() {
    super.initState();
    selectedDate = DateUtils.dateOnly(DateTime.now());
    displayedMonth = DateTime(selectedDate.year, selectedDate.month);
  }

  bool isSameDate(DateTime a, DateTime b) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

  DateTime taskDate(Map<String, dynamic> task) {
    final value = task['date'];

    if (value is DateTime) return DateUtils.dateOnly(value);

    return DateUtils.dateOnly(DateTime.now());
  }

  List<Map<String, dynamic>> get selectedDayTasks {
    return widget.tasks.where((task) {
      final daily = task['daily'] == true;
      final matchesDate = isSameDate(taskDate(task), selectedDate);

      return daily || matchesDate;
    }).toList()
      ..sort((a, b) {
        return (a['time'] ?? '').toString().compareTo(
          (b['time'] ?? '').toString(),
        );
      });
  }

  bool hasTasksOn(DateTime date) {
    return widget.tasks.any((task) {
      return task['daily'] == true ||
          isSameDate(taskDate(task), date);
    });
  }

  String get monthName {
    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December',
    ];

    return '${months[displayedMonth.month - 1]} ${displayedMonth.year}';
  }

  void changeMonth(int amount) {
    setState(() {
      displayedMonth = DateTime(
        displayedMonth.year,
        displayedMonth.month + amount,
      );
    });
  }

  void selectDate(DateTime date) {
    setState(() {
      selectedDate = DateUtils.dateOnly(date);
    });
  }

  IconData categoryIcon(String category) {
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
        return Icons.fitness_center_rounded;
      default:
        return Icons.category_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(
      displayedMonth.year,
      displayedMonth.month,
      1,
    );

    final startingOffset = firstDay.weekday - 1;

    final daysInMonth = DateUtils.getDaysInMonth(
      displayedMonth.year,
      displayedMonth.month,
    );

    final totalCells = ((startingOffset + daysInMonth + 6) ~/ 7) * 7;

    return Scaffold(
      backgroundColor: skyBlue,
      appBar: AppBar(
        backgroundColor: skyBlue,
        elevation: 0,
        foregroundColor: Colors.black,
        centerTitle: true,
        title: const Text(
          'My Calendar',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // COMPACT CALENDAR CARD
            Center(
              child: Container(
                width: 340,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // MONTH NAVIGATION
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: () => changeMonth(-1),
                          icon: const Icon(
                            Icons.chevron_left_rounded,
                            size: 23,
                          ),
                        ),
                        Text(
                          monthName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: () => changeMonth(1),
                          icon: const Icon(
                            Icons.chevron_right_rounded,
                            size: 23,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 5),

                    // WEEKDAYS
                    Row(
                      children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                          .map(
                            (day) => Expanded(
                          child: Center(
                            child: Text(
                              day,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                        ),
                      )
                          .toList(),
                    ),

                    const SizedBox(height: 5),

                    // CALENDAR DATES
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: totalCells,
                      gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 2,
                        crossAxisSpacing: 2,
                        childAspectRatio: 1.15,
                      ),
                      itemBuilder: (context, index) {
                        final dayNumber = index - startingOffset + 1;

                        if (dayNumber < 1 || dayNumber > daysInMonth) {
                          return const SizedBox();
                        }

                        final date = DateTime(
                          displayedMonth.year,
                          displayedMonth.month,
                          dayNumber,
                        );

                        final isSelected = isSameDate(date, selectedDate);
                        final isToday = isSameDate(
                          date,
                          DateUtils.dateOnly(DateTime.now()),
                        );
                        final hasReminder = hasTasksOn(date);

                        return GestureDetector(
                          onTap: () => selectDate(date),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? skyBlue
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                              border: isToday && !isSelected
                                  ? Border.all(
                                color: const Color(0xFF65BBD9),
                                width: 1,
                              )
                                  : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$dayNumber',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSelected || isToday
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: hasReminder
                                        ? const Color(0xFF2698C1)
                                        : Colors.transparent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 5),

                    // LEGEND AND TODAY BUTTON
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2698C1),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          'Reminder scheduled',
                          style: TextStyle(
                            fontSize: 9,
                            color: Colors.black54,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            final today =
                            DateUtils.dateOnly(DateTime.now());

                            setState(() {
                              selectedDate = today;
                              displayedMonth = DateTime(
                                today.year,
                                today.month,
                              );
                            });
                          },
                          child: const Text(
                            'Today',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // SELECTED DATE HEADING
            Row(
              children: [
                const Icon(
                  Icons.event_note_rounded,
                  color: Colors.black,
                  size: 20,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    '${selectedDate.day}/${selectedDate.month}/${selectedDate.year} Reminders',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${selectedDayTasks.length} tasks',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // DAY-WISE REMINDER LIST
            if (selectedDayTasks.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 25,
                  horizontal: 15,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.event_available_rounded,
                      size: 35,
                      color: Colors.black26,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'No reminders for this day',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Enjoy your free time! ✨',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...selectedDayTasks.map((task) {
                final category =
                (task['category'] ?? 'Personal').toString();
                final completed = task['completed'] == true;

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: skyBlue.withOpacity(0.6),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: lightBlue,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          categoryIcon(category),
                          color: Colors.black,
                          size: 19,
                        ),
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (task['title'] ?? 'Reminder').toString(),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                decoration: completed
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: completed
                                    ? Colors.black45
                                    : Colors.black,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              category,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 5),

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 14,
                            color: Colors.black54,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            (task['time'] ?? '').toString(),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (task['daily'] == true)
                            const Text(
                              'Daily',
                              style: TextStyle(
                                fontSize: 9,
                                color: Color(0xFF2698C1),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
