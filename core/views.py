# core/views.py - CORRECTED VERSION
from rest_framework import viewsets, permissions
from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response
from .models import Faculty, Department
from .serializers import FacultySerializer, DepartmentSerializer

class FacultyViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Faculty.objects.all().order_by('name')
    serializer_class = FacultySerializer
    permission_classes = [permissions.AllowAny]

class DepartmentViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Department.objects.all()
    serializer_class = DepartmentSerializer
    permission_classes = [permissions.AllowAny]

    def get_queryset(self):
        queryset = Department.objects.all()

        # Filter by faculty if provided
        faculty_id = self.request.query_params.get('faculty_id')
        if faculty_id:
            queryset = queryset.filter(faculty_id=faculty_id)

        return queryset.order_by('name')

# Add debug endpoints to help troubleshoot
@api_view(['GET'])
@permission_classes([permissions.AllowAny])
def debug_faculties(request):
    """Debug endpoint to check faculties"""
    faculties = Faculty.objects.all()
    
    data = []
    for faculty in faculties:
        data.append({
            'id': faculty.id,
            'name': faculty.name,
            'code': faculty.code,
            'department_count': faculty.departments.count() if hasattr(faculty, 'departments') else 0,
        })
    
    return Response({
        'debug': True,
        'message': 'Faculties debug endpoint',
        'count': faculties.count(),
        'faculties': data,
        'request_path': request.path,
        'full_url': request.build_absolute_uri(),
    })

@api_view(['GET'])
@permission_classes([permissions.AllowAny])
def debug_departments(request):
    """Debug endpoint to check departments"""
    departments = Department.objects.all()
    
    data = []
    for dept in departments:
        data.append({
            'id': dept.id,
            'name': dept.name,
            'code': dept.code,
            'faculty_id': dept.faculty.id if dept.faculty else None,
            'faculty_name': dept.faculty.name if dept.faculty else None,
        })
    
    return Response({
        'debug': True,
        'message': 'Departments debug endpoint',
        'count': departments.count(),
        'departments': data,
        'query_params': dict(request.query_params),
        'request_path': request.path,
    })