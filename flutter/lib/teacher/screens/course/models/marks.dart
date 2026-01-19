class CAMark {
  final String id;
  final String courseId;
  final String studentId;
  final String caTitle;
  final double marksObtained;
  final double totalMarks;
  final DateTime dateRecorded;

  CAMark({
    required this.id,
    required this.courseId,
    required this.studentId,
    required this.caTitle,
    required this.marksObtained,
    required this.totalMarks,
    required this.dateRecorded,
  });
}

class ExamMark {
  final String id;
  final String courseId;
  final String studentId;
  final double marksObtained;
  final double totalMarks;
  final String examType;
  final DateTime dateRecorded;

  ExamMark({
    required this.id,
    required this.courseId,
    required this.studentId,
    required this.marksObtained,
    required this.totalMarks,
    required this.examType,
    required this.dateRecorded,
  });
}