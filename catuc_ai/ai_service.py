# catuc_ai/ai_service.py
import requests
import logging
import json

logger = logging.getLogger(__name__)


class OpenRouterService:
    def __init__(self):
        self.api_key = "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"
        self.base_url = "https://openrouter.ai/api/v1/chat/completions"
        
        # Use smaller, faster models for better response time
        self.models = {
            'code': 'meta-llama/llama-3.2-3b-instruct:free',  # Fast 3B model
            'chat': 'google/gemma-3-27b-it:free'  # Good balance of speed and quality
        }
        
        # Optimized system prompts - shorter and more focused
        self.system_prompts = {
            'code': """You are CATUC AI Code Assistant. Help with programming assignments, explain concepts, debug code. Provide clean, well-commented code. Be concise and educational.""",
            
            'chat': """You are CATUC AI Assistant. Help with academic questions, research, and general inquiries. Be helpful, respectful, and concise."""
        }
    
    def send_message(self, messages, ai_type='chat'):
        """
        Send message to OpenRouter API with timeout optimizations
        
        Args:
            messages: List of message dicts with 'role' and 'content'
            ai_type: 'code' or 'chat'
        
        Returns:
            dict: Response with success status and content
        """
        try:
            # Optimize: Truncate conversation history to last 5 messages for faster processing
            recent_messages = messages[-5:] if len(messages) > 5 else messages
            
            # Build messages array with system prompt
            api_messages = [
                {
                    "role": "system",
                    "content": self.system_prompts.get(ai_type, self.system_prompts['chat'])
                }
            ]
            
            # Add conversation history
            for msg in recent_messages:
                api_messages.append({
                    "role": msg['role'],
                    "content": msg['content']
                })
            
            # Prepare request
            headers = {
                "Authorization": f"Bearer {self.api_key}",
                "Content-Type": "application/json",
                "HTTP-Referer": "http://localhost:8000",
                "X-Title": "CATUC AI Assistant"
            }
            
            # Optimized payload for faster responses
            payload = {
                "model": self.models[ai_type],
                "messages": api_messages,
                "temperature": 0.5,  # Balanced for consistency
                "max_tokens": 800,   # Reduced for faster generation
                "top_p": 0.9,
                "stream": False,     # Ensure non-streaming for simpler handling
            }
            
            logger.info(f"Sending request to OpenRouter for {ai_type} with model {self.models[ai_type]}")
            
            # Make request with shorter, layered timeouts
            # Connect timeout: 10s, Read timeout: 30s (total 40s max)
            response = requests.post(
                self.base_url,
                headers=headers,
                json=payload,
                timeout=(10, 30)  # (connect_timeout, read_timeout)
            )
            
            response.raise_for_status()
            data = response.json()
            
            # Extract response
            if 'choices' in data and len(data['choices']) > 0:
                content = data['choices'][0]['message']['content']
                tokens_used = data.get('usage', {}).get('total_tokens', 0)
                
                logger.info(f"Successfully received response in {response.elapsed.total_seconds():.2f}s")
                
                return {
                    'success': True,
                    'content': content,
                    'tokens_used': tokens_used,
                    'response_time': response.elapsed.total_seconds()
                }
            else:
                logger.error(f"Unexpected response format: {data}")
                return {
                    'success': False,
                    'error': 'Unexpected response format from AI service'
                }
                
        except requests.exceptions.Timeout:
            logger.error("Request timed out")
            return {
                'success': False,
                'error': 'Request timed out. The AI service is taking too long to respond.'
            }
        except requests.exceptions.RequestException as e:
            logger.error(f"Request error: {str(e)}")
            if hasattr(e, 'response') and e.response is not None:
                try:
                    error_detail = e.response.json()
                    logger.error(f"Error details: {json.dumps(error_detail, indent=2)}")
                except:
                    logger.error(f"Response text: {e.response.text[:200]}")
            
            return {
                'success': False,
                'error': f'Connection error: {str(e)}'
            }
        except Exception as e:
            logger.error(f"Error in send_message: {str(e)}", exc_info=True)
            return {
                'success': False,
                'error': str(e)
            }