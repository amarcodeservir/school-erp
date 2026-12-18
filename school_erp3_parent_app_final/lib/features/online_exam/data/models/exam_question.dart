class ExamQuestion {
  final int id;
  final String questionText;
  final Map<String, String> options;
  final int marks;

  ExamQuestion({
    required this.id,
    required this.questionText,
    required this.options,
    required this.marks,
  });

  // This factory is now more robust and protects against null values.
  factory ExamQuestion.fromJson(Map<String, dynamic> json) {
    return ExamQuestion(
      id: (json['id'] as num?)?.toInt() ?? 0,
      questionText: json['question'] as String? ?? 'Error: Question text not found.',
      options: Map<String, String>.from(json['options'] ?? {}),
      marks: (json['marks'] as num?)?.toInt() ?? 0,
    );
  }
}