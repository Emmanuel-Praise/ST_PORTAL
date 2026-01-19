# exam/views.py - SIMPLE VERSION WITHOUT AUTHENTICATION
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.db import transaction
from .models import CA, CAMark, Exam, ExamQuestion, ExamMark
from registrar.models import Course, Student, Teacher, CourseEnrollment

# ============ SIMPLE CA API ============

@api_view(['GET'])
def get_cas(request):
    """Get CAs for a course"""
    course_id = request.query_params.get('course_id')
    if not course_id:
        return Response({'error': 'course_id is required'}, status=status.HTTP_400_BAD_REQUEST)
    
    try:
        cas = CA.objects.filter(course_id=course_id, is_active=True)
        data = []
        for ca in cas:
            data.append({
                'id': ca.id,
                'title': ca.title,
                'total_marks': ca.total_marks,
                'created_at': ca.created_at.isoformat(),
                'updated_at': ca.updated_at.isoformat(),
                'course_id': ca.course.id,
                'teacher_id': ca.teacher.id,
                'student_count': ca.enrolled_students.count(),
            })
        return Response(data)
    except Exception as e:
        print(f'❌ Error getting CAs: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['POST'])
def create_ca(request):
    """Create a new CA"""
    try:
        print(f"🎯 Creating CA: {request.data}")
        
        course_id = request.data.get('course')
        teacher_id = request.data.get('teacher')  # This is teacher_id string like "TE-1111"
        title = request.data.get('title')
        total_marks = request.data.get('total_marks')
        
        if not all([course_id, teacher_id, title, total_marks]):
            return Response({'error': 'Missing required fields'}, status=status.HTTP_400_BAD_REQUEST)
        
        # Get teacher by teacher_id field (string like "TE-1111")
        try:
            teacher = Teacher.objects.get(teacher_id=teacher_id)
        except Teacher.DoesNotExist:
            return Response({'error': f'Teacher with ID {teacher_id} not found'}, status=status.HTTP_404_NOT_FOUND)
        
        try:
            course = Course.objects.get(id=course_id)
        except Course.DoesNotExist:
            return Response({'error': f'Course with ID {course_id} not found'}, status=status.HTTP_404_NOT_FOUND)
        
        # Check if teacher teaches this course
        if course.teacher != teacher:
            return Response({'error': 'You are not assigned to teach this course'}, status=status.HTTP_403_FORBIDDEN)
        
        # Create CA
        ca = CA.objects.create(
            course=course,
            teacher=teacher,
            title=title,
            total_marks=float(total_marks),
        )
        
        return Response({
            'id': ca.id,
            'title': ca.title,
            'total_marks': ca.total_marks,
            'message': 'CA created successfully'
        }, status=status.HTTP_201_CREATED)
        
    except Exception as e:
        print(f'❌ Error creating CA: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['POST'])
def delete_ca(request, ca_id):
    """Delete a CA"""
    try:
        print(f"🗑️ Deleting CA {ca_id}")
        
        teacher_id = request.data.get('teacher_id')
        if not teacher_id:
            return Response({'error': 'teacher_id is required'}, status=status.HTTP_400_BAD_REQUEST)
        
        try:
            ca = CA.objects.get(id=ca_id)
            teacher = Teacher.objects.get(teacher_id=teacher_id)
            
            if ca.teacher != teacher:
                return Response({'error': 'Only the creator can delete this CA'}, status=status.HTTP_403_FORBIDDEN)
            
            ca.is_active = False
            ca.save()
            
            return Response({'message': 'CA deleted successfully'})
            
        except CA.DoesNotExist:
            return Response({'error': f'CA with ID {ca_id} not found'}, status=status.HTTP_404_NOT_FOUND)
        except Teacher.DoesNotExist:
            return Response({'error': f'Teacher with ID {teacher_id} not found'}, status=status.HTTP_404_NOT_FOUND)
            
    except Exception as e:
        print(f'❌ Error deleting CA: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['GET'])
def get_ca_students(request, ca_id):
    """Get students for a CA"""
    try:
        ca = CA.objects.get(id=ca_id)
        students = ca.enrolled_students
        
        data = []
        for student in students:
            mark = CAMark.objects.filter(ca=ca, student=student).first()
            data.append({
                'id': student.id,
                'matricule': student.matricule,
                'name': student.full_name,
                'department': student.department.name,
                'marks_obtained': mark.marks_obtained if mark else None,
            })
        
        return Response(data)
        
    except CA.DoesNotExist:
        return Response({'error': f'CA with ID {ca_id} not found'}, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        print(f'❌ Error getting CA students: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['POST'])
def save_ca_marks(request, ca_id):
    """Save marks for a CA"""
    try:
        print(f"💾 Saving marks for CA {ca_id}")
        
        marks_data = request.data.get('marks', [])
        
        with transaction.atomic():
            for mark_data in marks_data:
                student_id = mark_data.get('student_id')
                marks_obtained = mark_data.get('marks_obtained')
                
                if student_id and marks_obtained is not None:
                    student = Student.objects.get(id=student_id)
                    ca = CA.objects.get(id=ca_id)
                    
                    # Validate marks don't exceed total
                    if marks_obtained > ca.total_marks:
                        return Response({
                            'error': f'Marks for student {student.matricule} exceed total marks'
                        }, status=status.HTTP_400_BAD_REQUEST)
                    
                    # Update or create mark
                    CAMark.objects.update_or_create(
                        ca=ca,
                        student=student,
                        defaults={'marks_obtained': marks_obtained}
                    )
        
        return Response({'success': True, 'message': 'Marks saved successfully'})
        
    except CA.DoesNotExist:
        return Response({'error': f'CA with ID {ca_id} not found'}, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        print(f'❌ Error saving CA marks: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

# ============ SIMPLE EXAM API ============

@api_view(['GET'])
def get_exams(request):
    """Get exams for a course"""
    course_id = request.query_params.get('course_id')
    semester = request.query_params.get('semester')
    year = request.query_params.get('year')
    
    if not course_id:
        return Response({'error': 'course_id is required'}, status=status.HTTP_400_BAD_REQUEST)
    
    try:
        exams = Exam.objects.filter(course_id=course_id)
        
        if semester:
            exams = exams.filter(semester=semester)
        if year:
            exams = exams.filter(year=year)
        
        data = []
        for exam in exams:
            data.append({
                'id': exam.id,
                'exam_type': exam.exam_type,
                'title': exam.title,
                'semester': exam.semester,
                'year': exam.year,
                'total_marks': exam.total_marks,
                'is_submitted': exam.is_submitted,
                'submission_count': exam.submission_count,
                'created_at': exam.created_at.isoformat(),
                'course_id': exam.course.id,
                'teacher_id': exam.teacher.id,
                'question_count': exam.question_count,
                'total_question_marks': exam.total_question_marks,
                'can_submit': exam.can_submit(),
                'student_count': exam.enrolled_students.count(),
            })
        return Response(data)
    except Exception as e:
        print(f'❌ Error getting exams: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['POST'])
def create_exam(request):
    """Create a new exam with questions"""
    try:
        print(f"🎯 Creating exam: {request.data}")
        
        course_id = request.data.get('course')
        teacher_id = request.data.get('teacher')
        exam_type = request.data.get('exam_type', 'final')
        title = request.data.get('title', 'Main Examination')
        semester = request.data.get('semester')
        year = request.data.get('year', 2026)
        questions = request.data.get('questions', [])
        
        if not all([course_id, teacher_id, semester, questions]):
            return Response({'error': 'Missing required fields'}, status=status.HTTP_400_BAD_REQUEST)
        
        # Get teacher by teacher_id field
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        course = Course.objects.get(id=course_id)
        
        # Check if teacher teaches this course
        if course.teacher != teacher:
            return Response({'error': 'You are not assigned to teach this course'}, status=status.HTTP_403_FORBIDDEN)
        
        with transaction.atomic():
            # Create exam
            exam = Exam.objects.create(
                course=course,
                teacher=teacher,
                exam_type=exam_type,
                title=title,
                semester=semester,
                year=year,
            )
            
            # Create questions
            for idx, question_data in enumerate(questions, 1):
                ExamQuestion.objects.create(
                    exam=exam,
                    question_number=idx,
                    description=question_data.get('description'),
                    max_marks=question_data.get('max_marks')
                )
        
        return Response({
            'id': exam.id,
            'title': exam.title,
            'message': 'Exam created successfully'
        }, status=status.HTTP_201_CREATED)
        
    except Teacher.DoesNotExist:
        return Response({'error': f'Teacher with ID {teacher_id} not found'}, status=status.HTTP_404_NOT_FOUND)
    except Course.DoesNotExist:
        return Response({'error': f'Course with ID {course_id} not found'}, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        print(f'❌ Error creating exam: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['GET'])
def get_exam_details(request, exam_id):
    """Get exam details with questions"""
    try:
        exam = Exam.objects.get(id=exam_id)
        questions = exam.questions.all()
        
        questions_data = []
        for question in questions:
            questions_data.append({
                'id': question.id,
                'question_number': question.question_number,
                'description': question.description,
                'max_marks': question.max_marks,
            })
        
        data = {
            'id': exam.id,
            'exam_type': exam.exam_type,
            'title': exam.title,
            'semester': exam.semester,
            'year': exam.year,
            'total_marks': exam.total_marks,
            'is_submitted': exam.is_submitted,
            'submission_count': exam.submission_count,
            'questions': questions_data,
            'question_count': exam.question_count,
            'total_question_marks': exam.total_question_marks,
            'can_submit': exam.can_submit(),
        }
        
        return Response(data)
    except Exam.DoesNotExist:
        return Response({'error': f'Exam with ID {exam_id} not found'}, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        print(f'❌ Error getting exam details: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['GET'])
def get_exam_students(request, exam_id):
    """Get students for an exam with their marks"""
    try:
        exam = Exam.objects.get(id=exam_id)
        students = exam.enrolled_students
        
        data = []
        for student in students:
            # Get marks for each question
            question_marks = []
            total_exam_marks = 0
            
            for question in exam.questions.all():
                exam_mark = ExamMark.objects.filter(
                    exam_question=question,
                    student=student
                ).first()
                
                marks_obtained = exam_mark.marks_obtained if exam_mark else None
                if marks_obtained is not None:
                    total_exam_marks += marks_obtained
                
                question_marks.append({
                    'question_id': question.id,
                    'question_number': question.question_number,
                    'description': question.description,
                    'max_marks': question.max_marks,
                    'marks_obtained': marks_obtained,
                    'is_marked': marks_obtained is not None,
                })
            
            data.append({
                'id': student.id,
                'matricule': student.matricule,
                'name': student.full_name,
                'department': student.department.name,
                'question_marks': question_marks,
                'total_exam_marks': total_exam_marks,
                'total_possible': exam.total_question_marks,
            })
        
        return Response(data)
        
    except Exam.DoesNotExist:
        return Response({'error': f'Exam with ID {exam_id} not found'}, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        print(f'❌ Error getting exam students: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['POST'])
def save_exam_question_marks(request, exam_id, question_id):
    """Save marks for a specific exam question"""
    try:
        print(f"💾 Saving marks for exam {exam_id}, question {question_id}")
        
        marks_data = request.data.get('marks', [])
        
        with transaction.atomic():
            for mark_data in marks_data:
                student_id = mark_data.get('student_id')
                marks_obtained = mark_data.get('marks_obtained')
                
                if student_id and marks_obtained is not None:
                    student = Student.objects.get(id=student_id)
                    question = ExamQuestion.objects.get(id=question_id, exam_id=exam_id)
                    
                    # Validate marks don't exceed question marks
                    if marks_obtained > question.max_marks:
                        return Response({
                            'error': f'Marks for student {student.matricule} exceed question marks'
                        }, status=status.HTTP_400_BAD_REQUEST)
                    
                    # Update or create mark
                    ExamMark.objects.update_or_create(
                        exam_question=question,
                        student=student,
                        defaults={'marks_obtained': marks_obtained}
                    )
        
        return Response({'success': True, 'message': 'Marks saved successfully'})
        
    except ExamQuestion.DoesNotExist:
        return Response({'error': 'Question not found'}, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        print(f'❌ Error saving exam marks: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['POST'])
def submit_exam(request, exam_id):
    """Submit exam (max 2 times)"""
    try:
        print(f"📤 Submitting exam {exam_id}")
        
        teacher_id = request.data.get('teacher_id')
        if not teacher_id:
            return Response({'error': 'teacher_id is required'}, status=status.HTTP_400_BAD_REQUEST)
        
        exam = Exam.objects.get(id=exam_id)
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        if exam.teacher != teacher:
            return Response({'error': 'Only the creator can submit this exam'}, status=status.HTTP_403_FORBIDDEN)
        
        if not exam.can_submit():
            return Response({'error': 'Exam has already been submitted twice'}, status=status.HTTP_400_BAD_REQUEST)
        
        # Count marked entries
        total_students = exam.enrolled_students.count()
        total_questions = exam.question_count
        marked_entries = ExamMark.objects.filter(
            exam_question__exam=exam,
            marks_obtained__isnull=False
        ).count()
        
        total_possible = total_students * total_questions
        completion_rate = (marked_entries / total_possible) * 100 if total_possible > 0 else 0
        
        exam.submission_count += 1
        exam.is_submitted = exam.submission_count >= 2
        exam.save()
        
        return Response({
            'success': True,
            'message': f'Exam submitted ({exam.submission_count}/2)',
            'completion_rate': completion_rate,
            'marked_entries': marked_entries,
            'total_possible': total_possible,
        })
        
    except Exam.DoesNotExist:
        return Response({'error': f'Exam with ID {exam_id} not found'}, status=status.HTTP_404_NOT_FOUND)
    except Teacher.DoesNotExist:
        return Response({'error': f'Teacher with ID {teacher_id} not found'}, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        print(f'❌ Error submitting exam: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

# ============ UTILITY ENDPOINTS ============

@api_view(['GET'])
def get_course_students(request, course_id):
    """Get all students enrolled in a course"""
    try:
        course = Course.objects.get(id=course_id)
        students = course.enrolled_students
        
        data = []
        for student in students:
            data.append({
                'id': student.id,
                'matricule': student.matricule,
                'name': student.full_name,
                'department': student.department.name,
            })
        
        return Response(data)
    except Course.DoesNotExist:
        return Response({'error': f'Course with ID {course_id} not found'}, status=status.HTTP_404_NOT_FOUND)
    except Exception as e:
        print(f'❌ Error getting course students: {e}')
        return Response({'error': str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

@api_view(['GET'])
def test_api(request):
    """Test endpoint"""
    return Response({
        'success': True,
        'message': 'Exam API is working!',
        'available_endpoints': [
            'GET /api/cas/?course_id=<course_id>',
            'POST /api/cas/create/',
            'POST /api/cas/<ca_id>/delete/',
            'GET /api/cas/<ca_id>/students/',
            'POST /api/cas/<ca_id>/marks/save/',
            'GET /api/exams/?course_id=<course_id>',
            'POST /api/exams/create/',
            'GET /api/exams/<exam_id>/',
            'GET /api/exams/<exam_id>/students/',
            'POST /api/exams/<exam_id>/questions/<question_id>/marks/save/',
            'POST /api/exams/<exam_id>/submit/',
            'GET /api/courses/<course_id>/students/',
        ]
    })