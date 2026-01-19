# resources/views.py - FIXED VERSION
from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.db.models import Q
import os

from registrar.models import Teacher, Course
from .models import CourseResource, VideoResource
from .serializers import (
    CourseResourceSerializer, 
    ResourceCreateSerializer,
    VideoResourceCreateSerializer,
)

@api_view(['GET'])
def get_course_resources(request, course_id):
    """Get all resources for a specific course - FIXED FILTERING"""
    try:
        course = Course.objects.get(id=course_id)
        
        # Get resources for the course
        resources = CourseResource.objects.filter(
            course=course,
            is_published=True
        ).order_by('-created_at')
        
        # Filter by resource type if provided - FIXED LOGIC
        resource_type = request.GET.get('type')
        if resource_type:
            if resource_type == 'file':
                # Include all file-based resources
                resources = resources.filter(
                    Q(resource_type='file') | 
                    Q(resource_type='document') |
                    Q(resource_type='presentation') |
                    Q(resource_type='other')
                )
            elif resource_type == 'video':
                resources = resources.filter(resource_type='video')
            elif resource_type == 'link':
                resources = resources.filter(resource_type='link')
        
        # Search if provided
        search = request.GET.get('search', '')
        if search:
            resources = resources.filter(
                Q(title__icontains=search) |
                Q(description__icontains=search) |
                Q(file_name__icontains=search)
            )
        
        serializer = CourseResourceSerializer(resources, many=True, context={'request': request})
        
        return Response({
            'success': True,
            'course': {
                'id': course.id,
                'code': course.code,
                'name': course.name,
            },
            'resources': serializer.data,
            'counts': {
                'total': resources.count(),
                'files': resources.filter(
                    Q(resource_type='file') | 
                    Q(resource_type='document') |
                    Q(resource_type='presentation') |
                    Q(resource_type='other')
                ).count(),
                'videos': resources.filter(resource_type='video').count(),
                'links': resources.filter(resource_type='link').count(),
            }
        })
        
    except Course.DoesNotExist:
        return Response(
            {'error': f'Course with ID {course_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading resources: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['POST'])
def create_resource(request, course_id, teacher_id):
    """Create a new resource - FIXED"""
    try:
        print(f"🎯 Creating resource for course {course_id}, teacher {teacher_id}")
        
        # Get course and teacher by teacher_id field (string)
        course = Course.objects.get(id=course_id)
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        if course.teacher != teacher:
            return Response(
                {'error': 'You are not assigned to teach this course'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        data = request.data
        
        # Handle file upload
        file = request.FILES.get('file') if 'file' in request.FILES else None
        
        # Determine resource type
        resource_type = data.get('resource_type', 'file')
        if file and resource_type == 'file':
            # Determine more specific type based on file extension
            file_name = file.name.lower()
            if file_name.endswith('.pdf'):
                resource_type = 'document'
            elif file_name.endswith(('.ppt', '.pptx')):
                resource_type = 'presentation'
            elif file_name.endswith(('.doc', '.docx')):
                resource_type = 'document'
            elif file_name.endswith(('.jpg', '.jpeg', '.png', '.gif')):
                resource_type = 'other'
        
        # Create resource
        resource = CourseResource.objects.create(
            course=course,
            teacher=teacher,
            faculty=teacher.faculty,
            title=data.get('title', 'Untitled'),
            description=data.get('description', ''),
            resource_type=resource_type,
            file=file,
            url=data.get('url'),
            is_published=data.get('is_published', True),
        )
        
        # Serialize the response
        serializer = CourseResourceSerializer(resource, context={'request': request})
        
        return Response({
            'success': True,
            'message': 'Resource created successfully',
            'resource': serializer.data
        }, status=201)
        
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with ID {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error creating resource: {e}')
        return Response({'error': str(e)}, status=500)

@api_view(['POST'])
def create_video_resource(request, course_id, teacher_id):
    """Create a video resource for a course - FIXED"""
    try:
        print(f"🎯 Creating video resource for course {course_id}, teacher {teacher_id}")
        
        # Get course and teacher by teacher_id field (string)
        course = Course.objects.get(id=course_id)
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Verify teacher teaches this course
        if course.teacher != teacher:
            return Response(
                {'error': 'You are not assigned to teach this course'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        data = request.data
        
        # Create the base resource
        resource = CourseResource.objects.create(
            course=course,
            teacher=teacher,
            faculty=teacher.faculty,
            title=data.get('title', 'Untitled Video'),
            description=data.get('description', ''),
            resource_type='video',
            url=data.get('url'),
            thumbnail_url=data.get('thumbnail_url'),
            is_published=True
        )
        
        # Create video details
        video = VideoResource.objects.create(
            resource=resource,
            platform=data.get('platform', 'youtube'),
            duration=data.get('duration'),
            embed_code=data.get('embed_code')
        )
        
        # Serialize the response
        serializer = CourseResourceSerializer(resource, context={'request': request})
        
        return Response({
            'success': True,
            'message': 'Video resource created successfully',
            'resource': serializer.data
        }, status=status.HTTP_201_CREATED)
            
    except Course.DoesNotExist:
        return Response(
            {'error': f'Course with ID {course_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with teacher_id {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error creating video resource: {e}')
        return Response(
            {'error': f'Failed to create video resource: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['DELETE'])
def delete_resource(request, resource_id, teacher_id):
    """Delete a resource - FIXED"""
    try:
        print(f"🗑️ Deleting resource {resource_id} for teacher {teacher_id}")
        
        resource = CourseResource.objects.get(id=resource_id)
        teacher = Teacher.objects.get(teacher_id=teacher_id)
        
        # Verify teacher owns this resource
        if resource.teacher != teacher:
            return Response(
                {'error': 'You can only delete your own resources'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        resource_title = resource.title
        
        # Delete file from storage if exists
        if resource.file:
            if os.path.isfile(resource.file.path):
                os.remove(resource.file.path)
        
        resource.delete()
        
        return Response({
            'success': True,
            'message': f'Resource "{resource_title}" deleted successfully'
        })
        
    except CourseResource.DoesNotExist:
        return Response(
            {'error': f'Resource with ID {resource_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Teacher.DoesNotExist:
        return Response(
            {'error': f'Teacher with teacher_id {teacher_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error deleting resource: {e}')
        return Response(
            {'error': f'Failed to delete resource: {str(e)}'},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def get_resource_detail(request, resource_id):
    """Get detailed information about a specific resource"""
    try:
        resource = CourseResource.objects.get(id=resource_id)
        
        serializer = CourseResourceSerializer(resource, context={'request': request})
        
        return Response({
            'success': True,
            'resource': serializer.data
        })
        
    except CourseResource.DoesNotExist:
        return Response(
            {'error': f'Resource with ID {resource_id} not found'},
            status=status.HTTP_404_NOT_FOUND
        )
    except Exception as e:
        print(f'❌ Error loading resource details: {e}')
        return Response(
            {'error': str(e)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

@api_view(['GET'])
def test_url(request):
    """Test endpoint to verify URLs are working"""
    return Response({
        'success': True,
        'message': 'Resources API is working',
        'available_endpoints': [
            'GET /api/resources/course/<course_id>/',
            'POST /api/resources/create/<course_id>/<teacher_id>/',
            'POST /api/resources/create/video/<course_id>/<teacher_id>/',
            'GET /api/resources/<resource_id>/',
            'DELETE /api/resources/<resource_id>/delete/<teacher_id>/',
        ]
    })