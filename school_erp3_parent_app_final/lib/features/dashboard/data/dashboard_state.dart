// lib/features/dashboard/data/dashboard_state.dart
class DashboardState {
  final List<dynamic> children;
  final dynamic selectedChild;
  final Map<String, dynamic>? dashboardData;
  final bool isLoadingDetails;

  DashboardState({
    this.children = const [],
    this.selectedChild,
    this.dashboardData,
    this.isLoadingDetails = false,
  });

  // Helper getters for easier access in the UI
  String get currencySymbol => dashboardData?['currency_symbol'] ?? '\$';
  Map<String, dynamic> get counts => dashboardData?['counts'] ?? {};
  Map<String, dynamic> get schoolDetails => dashboardData?['school_details'] ?? {}; // <<< ADDED
  String get academicSession => dashboardData?['academic_session'] ?? 'N/A'; // <<< ADDED
  Map<String, dynamic> get modules => dashboardData?['modules'] ?? {}; // <<< ADDED
  String? get chatbotLogo => dashboardData?['chatbot_logo'];

  DashboardState copyWith({
    List<dynamic>? children,
    dynamic selectedChild,
    Map<String, dynamic>? dashboardData,
    bool? isLoadingDetails,
  }) {
    return DashboardState(
      children: children ?? this.children,
      selectedChild: selectedChild ?? this.selectedChild,
      dashboardData: dashboardData ?? this.dashboardData,
      isLoadingDetails: isLoadingDetails ?? this.isLoadingDetails,
    );
  }
}