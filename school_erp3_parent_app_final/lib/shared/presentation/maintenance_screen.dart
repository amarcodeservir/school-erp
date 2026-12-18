import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MaintenanceScreen extends StatelessWidget {
  final String? message;
  final String? schoolName;

  const MaintenanceScreen({
    super.key,
    this.message,
    this.schoolName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.orange.shade800,
              Colors.orange.shade500,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.construction,
                  size: 100,
                  color: Colors.white,
                ),
                const SizedBox(height: 40),
                Text(
                  schoolName ?? 'School Portal',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28, // headlineMedium-adjacent for hero title
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Under Maintenance',
                  style: TextStyle(
                    fontSize: 20, // titleLarge scale
                    color: Colors.white70,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        message ?? 'Our portal is currently undergoing scheduled maintenance to improve your experience. We will be back shortly!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16, // titleMedium scale
                          color: Colors.grey.shade800,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 30),
                      ElevatedButton(
                        onPressed: () => context.go('/login'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: const Text('Check Again'),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const Text(
                  'Thank you for your patience.',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 14, // titleSmall scale
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
