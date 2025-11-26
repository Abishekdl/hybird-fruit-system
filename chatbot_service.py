"""
Chatbot Service for Fruit Recognition System
Handles all chatbot logic and responses
"""

import json
from typing import Dict, List, Optional
from datetime import datetime


class FruitChatbot:
    """Intelligent chatbot for fruit recognition assistance"""
    
    def __init__(self):
        self.conversation_history = []
        self.fruit_knowledge = self._load_fruit_knowledge()
        
    def _load_fruit_knowledge(self) -> Dict:
        """Load fruit knowledge base"""
        return {
            'varieties': {
                'apple': ['Golden Delicious', 'Granny Smith', 'Red Delicious'],
                'banana': ['Cavendish', 'Poovan', 'Red'],
                'grape': ['Black', 'Green', 'Red'],
                'mango': ['Kesar', 'Langra', 'Alphonso']
            },
            'nutrition': {
                'apple': 'Rich in fiber, vitamin C, and antioxidants. About 95 calories per medium apple.',
                'banana': 'High in potassium, vitamin B6, and fiber. About 105 calories per medium banana.',
                'grape': 'Contains antioxidants, vitamin K, and vitamin C. About 62 calories per cup.',
                'mango': 'Rich in vitamin C, vitamin A, and fiber. About 99 calories per cup.'
            },
            'storage': {
                'apple': 'Store in refrigerator for up to 4-6 weeks. Keep away from other fruits.',
                'banana': 'Store at room temperature. Refrigerate when ripe to slow ripening.',
                'grape': 'Store unwashed in refrigerator for up to 1 week in a ventilated bag.',
                'mango': 'Ripen at room temperature, then refrigerate for up to 5 days.'
            },
            'ripening': {
                'apple': 'Ready when firm with vibrant color. Avoid soft spots.',
                'banana': 'Yellow with brown spots indicates peak ripeness.',
                'grape': 'Should be plump and firmly attached to stems.',
                'mango': 'Yields slightly to pressure and has sweet aroma at stem.'
            }
        }
    
    def process_message(self, user_message: str, detection_context: Optional[Dict] = None) -> str:
        """
        Process user message and generate response
        
        Args:
            user_message: User's question/message
            detection_context: Optional context from recent detection results
        
        Returns:
            Chatbot response
        """
        message_lower = user_message.lower().strip()
        
        # Store in conversation history
        self.conversation_history.append({
            'timestamp': datetime.now().isoformat(),
            'user': user_message,
            'context': detection_context
        })
        
        # Greeting responses
        if any(word in message_lower for word in ['hello', 'hi', 'hey', 'greetings']):
            return self._greeting_response()
        
        # Help requests
        if any(word in message_lower for word in ['help', 'how', 'what can you']):
            return self._help_response()
        
        # Variety information
        if 'varieties' in message_lower or 'types' in message_lower or 'kinds' in message_lower:
            return self._varieties_response()
        
        # Accuracy questions
        if 'accuracy' in message_lower or 'accurate' in message_lower or 'reliable' in message_lower:
            return self._accuracy_response()
        
        # Nutrition questions
        if any(word in message_lower for word in ['nutrition', 'nutritional', 'calories', 'healthy', 'vitamins']):
            return self._nutrition_response(message_lower, detection_context)
        
        # Storage questions
        if any(word in message_lower for word in ['store', 'storage', 'keep', 'preserve']):
            return self._storage_response(message_lower, detection_context)
        
        # Ripening questions
        if any(word in message_lower for word in ['ripe', 'ripening', 'ready', 'mature']):
            return self._ripening_response(message_lower, detection_context)
        
        # Detection result questions
        if detection_context and any(word in message_lower for word in ['detected', 'found', 'result', 'what is']):
            return self._detection_result_response(detection_context)
        
        # Confidence questions
        if 'confidence' in message_lower or 'sure' in message_lower or 'certain' in message_lower:
            return self._confidence_response(detection_context)
        
        # Model information
        if any(word in message_lower for word in ['model', 'yolo', 'swin', 'ai', 'algorithm']):
            return self._model_info_response()
        
        # Default response
        return self._default_response()
    
    def _greeting_response(self) -> str:
        """Generate greeting response"""
        return "👋 Hi there! I'm your fruit recognition assistant. Upload an image to detect fruits, or ask me anything about fruits, nutrition, storage, or how the system works!"
    
    def _help_response(self) -> str:
        """Generate help response"""
        return """🤔 I can help you with:

📸 **Detection**: Upload fruit images for identification
🍎 **Varieties**: Learn about different fruit types
📊 **Accuracy**: System performance information
🥗 **Nutrition**: Nutritional facts about fruits
📦 **Storage**: How to store fruits properly
🌱 **Ripening**: Tips on fruit ripeness

Just ask me anything or upload an image to get started!"""
    
    def _varieties_response(self) -> str:
        """Generate varieties information"""
        varieties_text = "🍎 **Fruit Varieties I Can Detect:**\n\n"
        for fruit, types in self.fruit_knowledge['varieties'].items():
            varieties_text += f"**{fruit.title()}**: {', '.join(types)}\n"
        varieties_text += "\nTotal: 12 specific varieties across 4 fruit types!"
        return varieties_text
    
    def _accuracy_response(self) -> str:
        """Generate accuracy information"""
        return """📊 **System Accuracy:**

✅ Overall Classification: **91.4%**
🍌 Bananas: **~100%** (Near perfect!)
🍇 Grapes: **95-98%**
🍎 Apples: **91-97%**
🥭 Mangos: **67-90%**

The system uses a hybrid approach:
1. YOLO detects fruit location
2. Swin Transformer classifies variety

This two-stage process ensures high accuracy!"""
    
    def _nutrition_response(self, message: str, context: Optional[Dict]) -> str:
        """Generate nutrition information"""
        # Try to extract fruit type from message or context
        fruit_type = self._extract_fruit_type(message, context)
        
        if fruit_type and fruit_type in self.fruit_knowledge['nutrition']:
            return f"🥗 **{fruit_type.title()} Nutrition:**\n\n{self.fruit_knowledge['nutrition'][fruit_type]}"
        else:
            # General nutrition info
            return """🥗 **Fruit Nutrition:**

All fruits I detect are nutritious! Ask about a specific fruit:
• "What's the nutrition of apples?"
• "Are bananas healthy?"
• "Grape calories?"

Or upload an image and I'll tell you about that fruit!"""
    
    def _storage_response(self, message: str, context: Optional[Dict]) -> str:
        """Generate storage information"""
        fruit_type = self._extract_fruit_type(message, context)
        
        if fruit_type and fruit_type in self.fruit_knowledge['storage']:
            return f"📦 **{fruit_type.title()} Storage:**\n\n{self.fruit_knowledge['storage'][fruit_type]}"
        else:
            return """📦 **Fruit Storage Tips:**

Ask about a specific fruit:
• "How to store apples?"
• "Banana storage tips?"
• "Keep grapes fresh?"

Or upload an image and I'll provide storage tips!"""
    
    def _ripening_response(self, message: str, context: Optional[Dict]) -> str:
        """Generate ripening information"""
        fruit_type = self._extract_fruit_type(message, context)
        
        if fruit_type and fruit_type in self.fruit_knowledge['ripening']:
            return f"🌱 **{fruit_type.title()} Ripeness:**\n\n{self.fruit_knowledge['ripening'][fruit_type]}"
        else:
            return """🌱 **Fruit Ripeness Guide:**

Ask about a specific fruit:
• "When is an apple ripe?"
• "How to tell if banana is ready?"
• "Ripe mango signs?"

Or upload an image and I'll help assess ripeness!"""
    
    def _detection_result_response(self, context: Dict) -> str:
        """Generate response about detection results"""
        if not context or 'results' not in context:
            return "No detection results available. Please upload an image first!"
        
        results = context['results']
        if not results:
            return "No fruits were detected in the last image. Try uploading a clearer image with visible fruits!"
        
        response = f"🎯 **Detection Results:**\n\n"
        response += f"Found **{len(results)}** fruit(s):\n\n"
        
        for i, result in enumerate(results, 1):
            fruit_type = result.get('fruit_type', 'unknown')
            variety = result.get('variety', 'unknown')
            confidence = result.get('confidence', 0)
            response += f"{i}. **{variety}** ({fruit_type}) - {confidence}% confidence\n"
        
        return response
    
    def _confidence_response(self, context: Optional[Dict]) -> str:
        """Generate response about confidence scores"""
        if not context or 'results' not in context or not context['results']:
            return """🎯 **About Confidence Scores:**

Confidence indicates how certain the AI is about its prediction:
• **90-100%**: Very confident
• **70-89%**: Confident
• **50-69%**: Moderate confidence
• **Below 50%**: Low confidence

Upload an image to see confidence scores!"""
        
        results = context['results']
        avg_conf = sum(r.get('confidence', 0) for r in results) / len(results)
        
        return f"""🎯 **Confidence Analysis:**

Average confidence: **{avg_conf:.1f}%**

{self._interpret_confidence(avg_conf)}

The system combines detection and classification confidence for the final score."""
    
    def _interpret_confidence(self, confidence: float) -> str:
        """Interpret confidence level"""
        if confidence >= 90:
            return "✅ Excellent! Very reliable detection."
        elif confidence >= 70:
            return "👍 Good! Confident detection."
        elif confidence >= 50:
            return "⚠️ Moderate. Consider better lighting or angle."
        else:
            return "❌ Low confidence. Try a clearer image."
    
    def _model_info_response(self) -> str:
        """Generate model information"""
        return """🤖 **AI Model Information:**

**Hybrid Architecture:**
1. **YOLO (Detection)**: Finds fruit locations in images
2. **Swin Transformer (Classification)**: Identifies specific varieties

**Why Hybrid?**
• YOLO is fast and accurate for object detection
• Swin Transformer excels at fine-grained classification
• Combined: Best of both worlds!

**Training:**
• Trained on thousands of fruit images
• 91.4% accuracy on test data
• Continuous improvement through updates"""
    
    def _default_response(self) -> str:
        """Generate default response"""
        return """🤔 I'm not sure I understand. I can help with:

• 📸 Fruit detection and identification
• 🍎 Information about fruit varieties
• 🥗 Nutritional facts
• 📦 Storage tips
• 🌱 Ripeness indicators
• 📊 System accuracy and performance

Try asking something like:
• "What varieties can you detect?"
• "How accurate is the system?"
• "Tell me about apple nutrition"

Or simply upload a fruit image!"""
    
    def _extract_fruit_type(self, message: str, context: Optional[Dict]) -> Optional[str]:
        """Extract fruit type from message or context"""
        message_lower = message.lower()
        
        # Check message for fruit names
        for fruit in ['apple', 'banana', 'grape', 'mango']:
            if fruit in message_lower:
                return fruit
        
        # Check context for detected fruits
        if context and 'results' in context and context['results']:
            first_result = context['results'][0]
            return first_result.get('fruit_type')
        
        return None
    
    def get_conversation_history(self) -> List[Dict]:
        """Get conversation history"""
        return self.conversation_history
    
    def clear_history(self):
        """Clear conversation history"""
        self.conversation_history = []


# Singleton instance
_chatbot_instance = None

def get_chatbot() -> FruitChatbot:
    """Get or create chatbot instance"""
    global _chatbot_instance
    if _chatbot_instance is None:
        _chatbot_instance = FruitChatbot()
    return _chatbot_instance
