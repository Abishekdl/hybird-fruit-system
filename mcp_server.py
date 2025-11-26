"""
MCP Server for Fruit Recognition System
Connects to Google Gemini AI for intelligent responses
"""

import json
import os
from typing import Dict, Optional, List
import google.generativeai as genai
from datetime import datetime
import logging

# Setup logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


class MCPServer:
    """
    Model Context Protocol Server
    Connects detection results with Google Gemini AI
    """
    
    def __init__(self, api_key: Optional[str] = None):
        """
        Initialize MCP Server with Google Gemini
        
        Args:
            api_key: Google Gemini API key (or set GEMINI_API_KEY env variable)
        """
        # Get API key
        self.api_key = api_key or os.getenv('GEMINI_API_KEY')
        
        if not self.api_key:
            logger.warning("⚠️ No Gemini API key provided. Set GEMINI_API_KEY environment variable.")
            self.gemini_available = False
            self.model = None
        else:
            try:
                # Configure Gemini
                genai.configure(api_key=self.api_key)
                
                # Initialize model
                self.model = genai.GenerativeModel('gemini-2.5-flash')
                
                # Test connection
                test_response = self.model.generate_content("Hello")
                
                self.gemini_available = True
                logger.info("✅ Google Gemini AI connected successfully!")
                
            except Exception as e:
                logger.error(f"❌ Failed to connect to Gemini: {e}")
                self.gemini_available = False
                self.model = None
        
        # Context storage
        self.current_context = {}
        self.conversation_history = []
        self.max_history = 10
    
    def set_detection_context(self, detection_results: Dict):
        """
        Store detection results as context
        
        Args:
            detection_results: Results from fruit detection
        """
        self.current_context = {
            'timestamp': datetime.now().isoformat(),
            'detection_results': detection_results,
            'has_detection': len(detection_results.get('results', [])) > 0
        }
        
        logger.info(f"📊 Context updated: {len(detection_results.get('results', []))} fruits detected")
    
    def get_context_summary(self) -> str:
        """
        Get human-readable context summary for Gemini
        
        Returns:
            Formatted context string
        """
        if not self.current_context.get('has_detection'):
            return "No fruit detection results available. User hasn't uploaded an image yet."
        
        results = self.current_context['detection_results'].get('results', [])
        
        summary = "DETECTION RESULTS:\n"
        summary += f"Total fruits detected: {len(results)}\n\n"
        
        for i, result in enumerate(results, 1):
            fruit_type = result.get('fruit_type', 'unknown')
            variety = result.get('variety', 'unknown')
            confidence = result.get('confidence', 0)
            
            summary += f"{i}. {variety} ({fruit_type})\n"
            summary += f"   Confidence: {confidence}%\n"
        
        return summary
    
    def _is_fruit_related_question(self, question: str) -> bool:
        """
        Check if question is related to fruits and varieties
        
        Args:
            question: User's question
        
        Returns:
            True if fruit-related, False otherwise
        """
        question_lower = question.lower()
        
        # Fruit-related keywords
        fruit_keywords = [
            'fruit', 'apple', 'banana', 'grape', 'mango', 'orange', 'berry',
            'nutrition', 'vitamin', 'calorie', 'healthy', 'health',
            'store', 'storage', 'keep', 'preserve', 'refrigerate',
            'ripe', 'ripening', 'fresh', 'spoil',
            'recipe', 'cook', 'eat', 'taste', 'flavor',
            'variety', 'type', 'kind', 'species',
            'grow', 'plant', 'tree', 'cultivation',
            'detect', 'identify', 'recognize', 'classification',
            'red delicious', 'granny smith', 'golden delicious',
            'cavendish', 'poovan', 'alphonso', 'kesar', 'langra',
            'color', 'shape', 'size', 'texture',
            'juice', 'smoothie', 'salad', 'dessert',
            'organic', 'pesticide', 'wash',
            'seed', 'peel', 'skin', 'core',
            'sweet', 'sour', 'tart', 'bitter'
        ]
        
        # Check if any fruit keyword is in the question
        for keyword in fruit_keywords:
            if keyword in question_lower:
                return True
        
        # Check if asking about detected fruit
        if any(word in question_lower for word in ['this', 'detected', 'found', 'image', 'picture']):
            if self.current_context.get('has_detection'):
                return True
        
        return False
    
    def ask_gemini(self, user_question: str, include_context: bool = True) -> Dict:
        """
        Ask Google Gemini AI with optional detection context
        RESTRICTED: Only answers fruit and variety related questions
        
        Args:
            user_question: User's question
            include_context: Whether to include detection context
        
        Returns:
            Response dictionary with answer and metadata
        """
        if not self.gemini_available:
            return {
                'success': False,
                'response': "⚠️ Google Gemini AI is not available. Please set GEMINI_API_KEY environment variable.",
                'source': 'error'
            }
        
        # Check if question is fruit-related
        if not self._is_fruit_related_question(user_question):
            return {
                'success': False,
                'response': "Sorry, I am not allowed to respond to questions that are not related to fruits and their varieties. Please ask me about fruits, nutrition, storage, ripening, recipes, or the detected fruits in your image.",
                'source': 'restricted'
            }
        
        try:
            # Build prompt with context and restrictions
            if include_context and self.current_context.get('has_detection'):
                context_summary = self.get_context_summary()
                
                prompt = f"""You are a specialized fruit recognition assistant. You ONLY answer questions about fruits and their varieties.

DETECTION RESULTS:
{context_summary}

User's question: {user_question}

STRICT RULES:
1. ONLY answer questions about fruits, varieties, nutrition, storage, ripening, recipes, cultivation
2. If asked about anything else (politics, sports, general knowledge, etc.), politely decline
3. Use the detection results when relevant
4. Be friendly but stay focused on fruits
5. Keep responses concise but informative
6. Reference the detected fruit variety when applicable

Answer:"""
            else:
                prompt = f"""You are a specialized fruit recognition assistant. You ONLY answer questions about fruits and their varieties.

User's question: {user_question}

STRICT RULES:
1. ONLY answer questions about fruits, varieties, nutrition, storage, ripening, recipes, cultivation
2. If asked about anything else (politics, sports, general knowledge, etc.), politely decline
3. Be friendly but stay focused on fruits
4. Keep responses concise but informative

Answer:"""
            
            # Generate response
            logger.info(f"🤖 Asking Gemini: {user_question[:50]}...")
            response = self.model.generate_content(prompt)
            
            # Store in conversation history
            self._add_to_history(user_question, response.text)
            
            return {
                'success': True,
                'response': response.text,
                'source': 'gemini',
                'has_context': include_context and self.current_context.get('has_detection', False)
            }
            
        except Exception as e:
            logger.error(f"❌ Gemini error: {e}")
            return {
                'success': False,
                'response': f"Sorry, I encountered an error: {str(e)}",
                'source': 'error'
            }
    
    def chat(self, user_message: str) -> str:
        """
        Simple chat interface
        
        Args:
            user_message: User's message
        
        Returns:
            AI response text
        """
        result = self.ask_gemini(user_message, include_context=True)
        return result['response']
    
    def _add_to_history(self, question: str, answer: str):
        """Add to conversation history"""
        self.conversation_history.append({
            'timestamp': datetime.now().isoformat(),
            'question': question,
            'answer': answer,
            'had_context': self.current_context.get('has_detection', False)
        })
        
        # Maintain max history
        if len(self.conversation_history) > self.max_history:
            self.conversation_history.pop(0)
    
    def get_conversation_history(self) -> List[Dict]:
        """Get conversation history"""
        return self.conversation_history
    
    def clear_context(self):
        """Clear detection context"""
        self.current_context = {}
        logger.info("🗑️ Context cleared")
    
    def clear_history(self):
        """Clear conversation history"""
        self.conversation_history = []
        logger.info("🗑️ History cleared")
    
    def get_status(self) -> Dict:
        """Get server status"""
        return {
            'gemini_available': self.gemini_available,
            'has_context': self.current_context.get('has_detection', False),
            'conversation_length': len(self.conversation_history),
            'model': 'gemini-pro' if self.gemini_available else None
        }


# Singleton instance
_mcp_server_instance = None

def get_mcp_server(api_key: Optional[str] = None) -> MCPServer:
    """Get or create MCP server instance"""
    global _mcp_server_instance
    if _mcp_server_instance is None:
        _mcp_server_instance = MCPServer(api_key)
    return _mcp_server_instance


# Test function
def test_mcp_server():
    """Test MCP server functionality"""
    print("🧪 Testing MCP Server...")
    print("=" * 60)
    
    # Initialize server
    server = get_mcp_server()
    
    # Check status
    status = server.get_status()
    print(f"\n📊 Status:")
    print(f"   Gemini Available: {status['gemini_available']}")
    print(f"   Model: {status['model']}")
    
    if not status['gemini_available']:
        print("\n⚠️ Gemini not available. Set GEMINI_API_KEY environment variable.")
        print("   Example: export GEMINI_API_KEY='your-api-key-here'")
        return
    
    # Test without context
    print("\n🤖 Test 1: Question without detection context")
    response = server.chat("What are the health benefits of apples?")
    print(f"   Q: What are the health benefits of apples?")
    print(f"   A: {response[:150]}...")
    
    # Add mock detection context
    print("\n🤖 Test 2: Question with detection context")
    mock_detection = {
        'results': [{
            'fruit_type': 'apple',
            'variety': 'Red Delicious',
            'confidence': 92.5
        }]
    }
    server.set_detection_context(mock_detection)
    
    response = server.chat("What did you detect in my image?")
    print(f"   Q: What did you detect in my image?")
    print(f"   A: {response[:150]}...")
    
    response = server.chat("How should I store this fruit?")
    print(f"   Q: How should I store this fruit?")
    print(f"   A: {response[:150]}...")
    
    # Show history
    print(f"\n📜 Conversation History: {len(server.get_conversation_history())} messages")
    
    print("\n✅ MCP Server test complete!")


if __name__ == '__main__':
    test_mcp_server()
