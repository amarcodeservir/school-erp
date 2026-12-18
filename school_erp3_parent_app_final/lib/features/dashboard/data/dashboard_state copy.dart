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