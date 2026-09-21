import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../../core/api_client.dart';
import '../../core/app_strings.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    final user = controller.user!;
    final tabs = user.type == 'teacher'
        ? const [
            AppStrings.home,
            AppStrings.attendance,
            AppStrings.homework,
            AppStrings.messages,
            AppStrings.more,
          ]
        : const [
            AppStrings.home,
            AppStrings.timetable,
            AppStrings.homework,
            AppStrings.grades,
            AppStrings.more,
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text('${AppStrings.welcome} ${user.name}'),
        actions: [
          TextButton(
            onPressed: controller.busy ? null : controller.logout,
            child: const Text(AppStrings.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SummaryCard(user: user),
          const SizedBox(height: 18),
          Text(
            user.type == 'teacher'
                ? AppStrings.teacherReady
                : AppStrings.studentReady,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        destinations: [
          for (final tab in tabs)
            NavigationDestination(icon: const Icon(Icons.circle), label: tab),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.user});

  final ApiUser user;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user.schoolName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(user.year ?? ''),
            if (user.className != null) Text(user.className!),
            if (user.sectionName != null) Text(user.sectionName!),
          ],
        ),
      ),
    );
  }
}
