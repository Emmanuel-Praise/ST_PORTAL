# exams/models.py
from django.db import models
from django.core.validators import MinValueValidator, MaxValueValidator
from django.utils import timezone
from registrar.models import Course, Student, Teacher

class CA(models.Model):
    """Continuous Assessment created by teacher"""
    course = models.ForeignKey(Course, on_delete=models.CASCADE, related_name='cas')
    teacher = models.ForeignKey(Teacher, on_delete=models.CASCADE, related_name='created_cas')
    title = models.CharField(max_length=200, help_text="e.g., Quiz 1, Assignment 2, Midterm")
    total_marks = models.FloatField(
        validators=[MinValueValidator(1), MaxValueValidator(100)],
        help_text="Total marks for this CA"
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    is_active = models.BooleanField(default=True)
    
    class Meta:
        ordering = ['-created_at']
        unique_together = ['course', 'title']
    
    def __str__(self):
        return f"{self.title} - {self.course.code}"
    
    @property
    def enrolled_students(self):
        """Get all students enrolled in this course"""
        from registrar.models import CourseEnrollment
        return Student.objects.filter(
            enrollments__course=self.course,
            enrollments__is_active=True
        ).distinct()
    
    @property
    def total_possible_marks(self):
        """Sum of total marks for all active CAs in this course"""
        return CA.objects.filter(
            course=self.course,
            is_active=True
        ).aggregate(total=models.Sum('total_marks'))['total'] or 0


class CAMark(models.Model):
    """Marks for each student in a CA"""
    ca = models.ForeignKey(CA, on_delete=models.CASCADE, related_name='ca_marks')
    student = models.ForeignKey(Student, on_delete=models.CASCADE, related_name='ca_marks')
    marks_obtained = models.FloatField(
        validators=[MinValueValidator(0)],
        help_text="Marks obtained by student"
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        unique_together = ['ca', 'student']
        ordering = ['student__matricule']
    
    def __str__(self):
        return f"{self.student.matricule} - {self.ca.title}: {self.marks_obtained}/{self.ca.total_marks}"
    
    @property
    def percentage(self):
        """Calculate percentage score"""
        if self.ca.total_marks > 0:
            return (self.marks_obtained / self.ca.total_marks) * 100
        return 0


class Exam(models.Model):
    """Exam details with question breakdown"""
    SEMESTER_CHOICES = [
        (1, 'Semester 1'),
        (2, 'Semester 2'),
    ]
    
    EXAM_TYPE_CHOICES = [
        ('midterm', 'Midterm Exam'),
        ('final', 'Final Exam'),
        ('supplementary', 'Supplementary Exam'),
        ('practical', 'Practical Exam'),
    ]
    
    course = models.ForeignKey(Course, on_delete=models.CASCADE, related_name='exams')
    teacher = models.ForeignKey(Teacher, on_delete=models.CASCADE, related_name='created_exams')
    exam_type = models.CharField(max_length=50, choices=EXAM_TYPE_CHOICES, default='final')
    title = models.CharField(max_length=200, default="Main Examination")
    semester = models.IntegerField(choices=SEMESTER_CHOICES)
    year = models.IntegerField(default=timezone.now().year)
    total_marks = models.FloatField(default=60, validators=[MinValueValidator(1), MaxValueValidator(60)])
    is_submitted = models.BooleanField(default=False)
    submission_count = models.IntegerField(default=0, validators=[MaxValueValidator(2)])
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        ordering = ['-year', '-semester', '-created_at']
        unique_together = ['course', 'semester', 'year', 'exam_type']
    
    def __str__(self):
        return f"{self.get_exam_type_display()} - {self.course.code} ({self.semester}/{self.year})"
    
    def can_submit(self):
        """Check if exam can be submitted (max 2 times)"""
        return self.submission_count < 2
    
    @property
    def question_count(self):
        """Get number of questions in this exam"""
        return self.questions.count()
    
    @property
    def total_question_marks(self):
        """Sum of marks for all questions"""
        return self.questions.aggregate(total=models.Sum('max_marks'))['total'] or 0
    
    @property
    def enrolled_students(self):
        """Get all students enrolled in this course"""
        from registrar.models import CourseEnrollment
        return Student.objects.filter(
            enrollments__course=self.course,
            enrollments__is_active=True
        ).distinct()


class ExamQuestion(models.Model):
    """Individual questions in an exam with marks allocation"""
    exam = models.ForeignKey(Exam, on_delete=models.CASCADE, related_name='questions')
    question_number = models.IntegerField(validators=[MinValueValidator(1)])
    description = models.CharField(max_length=500, help_text="Question description or type")
    max_marks = models.FloatField(validators=[MinValueValidator(0.5)])  # Changed from 'marks' to 'max_marks'
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        ordering = ['question_number']
        unique_together = ['exam', 'question_number']
    
    def __str__(self):
        return f"Q{self.question_number}: {self.description} ({self.max_marks} marks)"


class ExamMark(models.Model):
    """Marks for each student per exam question"""
    exam_question = models.ForeignKey(ExamQuestion, on_delete=models.CASCADE, related_name='student_marks')  # Changed related_name
    student = models.ForeignKey(Student, on_delete=models.CASCADE, related_name='exam_marks')
    marks_obtained = models.FloatField(
        validators=[MinValueValidator(0)],
        null=True,
        blank=True,
        help_text="Leave blank if not marked yet"
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        unique_together = ['exam_question', 'student']
        ordering = ['student__matricule']
    
    def __str__(self):
        return f"{self.student.matricule} - Q{self.exam_question.question_number}: {self.marks_obtained or 0}/{self.exam_question.max_marks}"
    
    @property
    def is_marked(self):
        """Check if this question has been marked"""
        return self.marks_obtained is not None


class FinalResult(models.Model):
    """Final calculated results (CA converted to 30 + Exam 60)"""
    course = models.ForeignKey(Course, on_delete=models.CASCADE, related_name='final_results')
    student = models.ForeignKey(Student, on_delete=models.CASCADE, related_name='final_results')
    semester = models.IntegerField(choices=Exam.SEMESTER_CHOICES)
    year = models.IntegerField()
    total_ca_marks = models.FloatField(default=0, help_text="Total CA marks obtained")
    total_ca_possible = models.FloatField(default=0, help_text="Total possible CA marks")
    ca_score_out_of_30 = models.FloatField(default=0, help_text="CA converted to 30")
    exam_score = models.FloatField(default=0, help_text="Exam marks (out of 60)")
    total_score = models.FloatField(default=0, help_text="Total (out of 90)")
    percentage = models.FloatField(default=0, help_text="Percentage score")
    grade = models.CharField(max_length=2, blank=True)
    is_published = models.BooleanField(default=False)
    calculated_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        unique_together = ['course', 'student', 'semester', 'year']
        ordering = ['-year', '-semester', 'student__matricule']
    
    def __str__(self):
        return f"{self.student.matricule} - {self.course.code}: {self.total_score}/90 ({self.grade})"
    
    def calculate_grade(self):
        """Calculate grade based on percentage"""
        if self.percentage >= 70:
            return 'A'
        elif self.percentage >= 60:
            return 'B'
        elif self.percentage >= 50:
            return 'C'
        elif self.percentage >= 45:
            return 'D'
        elif self.percentage >= 40:
            return 'E'
        else:
            return 'F'
    
    def save(self, *args, **kwargs):
        """Calculate final results before saving"""
        if self.total_ca_possible > 0:
            # Convert CA to 30: (obtained/possible) * 30
            self.ca_score_out_of_30 = (self.total_ca_marks / self.total_ca_possible) * 30
        
        # Total = CA (30) + Exam (60)
        self.total_score = self.ca_score_out_of_30 + self.exam_score
        
        # Percentage (out of 90)
        self.percentage = (self.total_score / 90) * 100 if self.total_score > 0 else 0
        
        # Calculate grade
        self.grade = self.calculate_grade()
        
        super().save(*args, **kwargs)