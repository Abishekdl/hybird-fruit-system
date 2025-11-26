"""
FastAPI Web Application with Google Gemini AI Integration
Modern UI with image upload, results display, and Gemini-powered chatbot
"""

from fastapi import FastAPI, File, UploadFile, HTTPException
from fastapi.responses import HTMLResponse, JSONResponse
from fastapi.middleware.cors import CORSMiddleware
import uvicorn
import cv2
import numpy as np
from hybrid_fruit_recognition import HybridFruitRecognition
from mcp_server import get_mcp_server
import base64
import os
from datetime import datetime

app = FastAPI(title="Fruit Recognition System with Gemini AI", version="2.0.0")

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Initialize services
print("🍎 Initializing Hybrid Fruit Recognition System...")
print("🤖 Initializing Google Gemini AI...")

# Get Gemini API key - You can set it here directly or use environment variable
# Option 1: Set directly in code (easier for testing)
GEMINI_API_KEY = 'set your own api key'

# Option 2: Use environment variable (more secure for production)
# GEMINI_API_KEY = os.getenv('GEMINI_API_KEY')

if not GEMINI_API_KEY:
    print("⚠️ WARNING: GEMINI_API_KEY not set!")
    print("   Set it directly in the code or use environment variable")
    print("   Environment: export GEMINI_API_KEY='your-api-key-here'")

try:
    print("🔧 Step 1: Initializing fruit detector...")
    fruit_detector = HybridFruitRecognition(confidence_threshold=0.4)
    print("✅ Fruit detection system ready!")
    
    print("🔧 Step 2: Initializing MCP server...")
    mcp_server = get_mcp_server(GEMINI_API_KEY)
    print("✅ MCP server created!")
    
    print("🔧 Step 3: Checking MCP status...")
    status = mcp_server.get_status()
    print(f"✅ Status retrieved: {status}")
    
    if status['gemini_available']:
        print("✅ Google Gemini AI connected!")
        print(f"✅ Model: {status['model']}")
        print("✅ Restricted to fruit-related questions only")
    else:
        print("⚠️ Gemini AI not available (API key missing)")
        print("   Chatbot will show error messages")
    
except Exception as e:
    print(f"❌ Failed to initialize: {e}")
    print(f"❌ Error type: {type(e).__name__}")
    import traceback
    print("❌ Full traceback:")
    traceback.print_exc()
    fruit_detector = None
    mcp_server = None

@app.get("/", response_class=HTMLResponse)
async def home():
    """Serve the main web interface"""
    return HTML_TEMPLATE

@app.post("/api/detect")
async def detect_fruit(file: UploadFile = File(...)):
    """Detect and classify fruits in uploaded image"""
    print(f"📸 Received file upload: {file.filename}, size: {file.size}, type: {file.content_type}")
    
    if fruit_detector is None:
        print("❌ Fruit detector not initialized")
        raise HTTPException(status_code=500, detail="System not initialized")
    
    # Check file type
    if not file.content_type or not file.content_type.startswith('image/'):
        print(f"❌ Invalid file type: {file.content_type}")
        raise HTTPException(status_code=400, detail="Please upload an image file")
    
    try:
        # Read image
        print("📖 Reading image data...")
        contents = await file.read()
        print(f"📊 Image data size: {len(contents)} bytes")
        
        if len(contents) == 0:
            raise HTTPException(status_code=400, detail="Empty file")
        
        nparr = np.frombuffer(contents, np.uint8)
        image = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        
        if image is None:
            print("❌ Failed to decode image")
            raise HTTPException(status_code=400, detail="Invalid image format or corrupted file")
        
        print(f"✅ Image decoded successfully: {image.shape}")
        
        # Run detection
        print("🔍 Running fruit detection...")
        results = fruit_detector.predict(image)
        print(f"✅ Detection complete: {len(results['results'])} fruits found")
        
        # Store in MCP server for Gemini context
        detection_data = {
            'results': []
        }
        
        DETECTION_THRESHOLD = 80.0  # Minimum confidence for fruit type (80%)
        CLASSIFICATION_THRESHOLD = 80.0  # Minimum confidence for variety (80%)
        
        # Supported fruits (what the model was trained on)
        SUPPORTED_FRUITS = ['apple', 'banana', 'grape', 'mango']
        
        for i, result in enumerate(results['results']):
            combined_confidence = round(result['combined_confidence'] * 100, 1)
            detection_confidence = round(result['detection']['confidence'] * 100, 1)
            classification_confidence = round(result['classification']['confidence'] * 100, 1)
            
            # Determine fruit type based on COMBINED confidence (more accurate)
            detected_class = result['detection']['class_name']
            
            # Use combined confidence for overall decision
            if combined_confidence < DETECTION_THRESHOLD:
                fruit_type = 'Unknown Fruit'
                variety = 'Unknown variety'
                print(f"⚠️ Low combined confidence ({combined_confidence}%) - fruit unknown")
                print(f"   Detection: {detection_confidence}%, Classification: {classification_confidence}%")
                print(f"   (Model guessed: {detected_class}, but confidence too low)")
            else:
                fruit_type = detected_class
                # Still check classification confidence for variety
                if classification_confidence < CLASSIFICATION_THRESHOLD:
                    variety = 'Unknown variety'
                    print(f"✅ Detection: {fruit_type} ({combined_confidence}%)")
                    print(f"⚠️ Low classification confidence ({classification_confidence}%) - variety unknown")
                else:
                    variety = result['classification']['variety'].replace('_', ' ').title()
                    print(f"✅ Detection: {fruit_type} ({combined_confidence}%)")
                    print(f"✅ Classification: {variety} ({classification_confidence}%)")
            
            detection_data['results'].append({
                'index': i,
                'fruit_type': fruit_type,
                'variety': variety,
                'confidence': combined_confidence,
                'detection_confidence': detection_confidence,
                'classification_confidence': classification_confidence,
                'is_low_confidence': (detection_confidence < DETECTION_THRESHOLD or 
                                     classification_confidence < CLASSIFICATION_THRESHOLD)
            })
        
        mcp_server.set_detection_context(detection_data)
        
        # Create visualization without info overlay
        vis_image = fruit_detector.visualize_results(image, results, show_details=False, show_info_overlay=False)
        
        # Convert to base64
        _, buffer = cv2.imencode('.jpg', vis_image)
        img_base64 = base64.b64encode(buffer).decode('utf-8')
        
        print("✅ Returning results to frontend")
        return JSONResponse({
            'success': True,
            'image': f"data:image/jpeg;base64,{img_base64}",
            'results': detection_data['results'],
            'total_detected': len(detection_data['results']),
            'processing_time': round(results['timing']['total_time'], 3)
        })
        
    except HTTPException:
        raise
    except Exception as e:
        print(f"❌ Unexpected error: {e}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=f"Processing error: {str(e)}")

@app.post("/api/chat")
async def chat(message: dict):
    """Chat with Google Gemini AI - Restricted to fruit-related questions only"""
    if mcp_server is None:
        raise HTTPException(status_code=500, detail="MCP server not initialized")
    
    user_message = message.get('message', '')
    
    if not user_message:
        return {'response': "Please type a message!"}
    
    try:
        # Get response from MCP server (includes restriction check)
        result = mcp_server.ask_gemini(user_message, include_context=True)
        
        return {
            'response': result['response'],
            'source': result.get('source', 'gemini')
        }
        
    except Exception as e:
        return {'response': f"Sorry, I encountered an error: {str(e)}"}

@app.get("/api/health")
async def health_check():
    """Health check endpoint"""
    if not (fruit_detector and mcp_server):
        return {
            'status': 'error',
            'message': 'Services not initialized'
        }
    
    mcp_status = mcp_server.get_status()
    
    return {
        'status': 'healthy' if mcp_status['gemini_available'] else 'partial',
        'services': {
            'fruit_detector': fruit_detector is not None,
            'mcp_server': mcp_server is not None,
            'gemini_ai': mcp_status['gemini_available']
        },
        'gemini_model': mcp_status.get('model'),
        'has_context': mcp_status.get('has_context', False),
        'restrictions': 'Fruit-related questions only',
        'timestamp': datetime.now().isoformat()
    }

@app.get("/api/context")
async def get_context():
    """Get current MCP context summary"""
    if mcp_server is None:
        raise HTTPException(status_code=500, detail="MCP server not initialized")
    
    return {
        'has_context': mcp_server.current_context.get('has_detection', False),
        'context_summary': mcp_server.get_context_summary(),
        'conversation_length': len(mcp_server.get_conversation_history())
    }

@app.post("/api/clear_context")
async def clear_context():
    """Clear current detection context and conversation"""
    if mcp_server is None:
        raise HTTPException(status_code=500, detail="MCP server not initialized")
    
    mcp_server.clear_context()
    mcp_server.clear_history()
    
    return {'success': True, 'message': 'Context and conversation cleared'}

@app.get("/api/conversation_history")
async def get_conversation_history():
    """Get conversation history"""
    if mcp_server is None:
        raise HTTPException(status_code=500, detail="MCP server not initialized")
    
    history = mcp_server.get_conversation_history()
    return {'history': history, 'count': len(history)}

# HTML Template with improved chatbot formatting
HTML_TEMPLATE = r"""
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>🍎 Fruit Recognition System</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }
        
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', 'Roboto', 'Oxygen', 'Ubuntu', 'Cantarell', sans-serif;
            background: linear-gradient(135deg, #6366f1 0%, #8b5cf6 50%, #d946ef 100%);
            min-height: 100vh;
            padding: 20px;
            position: relative;
            overflow-x: hidden;
        }
        
        body::before {
            content: '';
            position: fixed;
            top: 0;
            left: 0;
            right: 0;
            bottom: 0;
            background: 
                radial-gradient(circle at 20% 50%, rgba(99, 102, 241, 0.3) 0%, transparent 50%),
                radial-gradient(circle at 80% 80%, rgba(139, 92, 246, 0.3) 0%, transparent 50%),
                radial-gradient(circle at 40% 20%, rgba(217, 70, 239, 0.2) 0%, transparent 50%);
            pointer-events: none;
            z-index: 0;
        }
        
        .container {
            max-width: 1600px;
            margin: 0 auto;
            display: grid;
            grid-template-columns: 1fr 380px;
            gap: 24px;
            height: calc(100vh - 40px);
            position: relative;
            z-index: 1;
        }
        
        /* Main Content */
        .main-content {
            background: white;
            border-radius: 20px;
            box-shadow: 0 15px 40px rgba(0,0,0,0.15);
            padding: 40px;
            overflow-y: auto;
            border: 1px solid rgba(255,255,255,0.2);
        }
        
        .main-content::-webkit-scrollbar {
            width: 8px;
        }
        
        .main-content::-webkit-scrollbar-track {
            background: #f1f1f1;
            border-radius: 4px;
        }
        
        .main-content::-webkit-scrollbar-thumb {
            background: #667eea;
            border-radius: 4px;
        }
        
        .header {
            text-align: center;
            margin-bottom: 40px;
            padding-bottom: 20px;
            border-bottom: 2px solid #f0f0f0;
        }
        
        .header h1 {
            font-size: 42px;
            color: #333;
            margin-bottom: 12px;
            font-weight: 700;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
        }
        
        .header p {
            color: #666;
            font-size: 18px;
        }
        
        .upload-section {
            background: linear-gradient(135deg, #f8f9fa 0%, #ffffff 100%);
            border: 3px dashed #667eea;
            border-radius: 20px;
            padding: 60px 40px;
            text-align: center;
            margin-bottom: 30px;
            transition: all 0.3s ease;
            position: relative;
            overflow: hidden;
        }
        
        .upload-section::before {
            content: '';
            position: absolute;
            top: -50%;
            left: -50%;
            width: 200%;
            height: 200%;
            background: radial-gradient(circle, rgba(102, 126, 234, 0.05) 0%, transparent 70%);
            animation: pulse 3s ease-in-out infinite;
        }
        
        @keyframes pulse {
            0%, 100% { transform: scale(1); opacity: 0.5; }
            50% { transform: scale(1.1); opacity: 0.8; }
        }
        
        .upload-section:hover {
            border-color: #764ba2;
            background: linear-gradient(135deg, #f0f0f5 0%, #fafafa 100%);
            transform: translateY(-2px);
            box-shadow: 0 8px 20px rgba(102, 126, 234, 0.2);
        }
        
        .upload-section input[type="file"] {
            display: none;
        }
        
        .upload-btn {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 16px 45px;
            border: none;
            border-radius: 30px;
            font-size: 17px;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
            box-shadow: 0 4px 15px rgba(102, 126, 234, 0.4);
            position: relative;
            z-index: 1;
        }
        
        .upload-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 6px 20px rgba(102, 126, 234, 0.5);
        }
        
        .upload-btn:active {
            transform: translateY(0);
            box-shadow: 0 2px 10px rgba(102, 126, 234, 0.3);
        }
        
        .loading {
            display: none;
            text-align: center;
            padding: 60px 20px;
        }
        
        .spinner {
            border: 5px solid #f3f3f3;
            border-top: 5px solid #667eea;
            border-right: 5px solid #764ba2;
            border-radius: 50%;
            width: 70px;
            height: 70px;
            animation: spin 1s linear infinite;
            margin: 0 auto 20px;
        }
        
        @keyframes spin {
            0% { transform: rotate(0deg); }
            100% { transform: rotate(360deg); }
        }
        
        .loading p {
            font-size: 18px;
            color: #667eea;
            font-weight: 600;
        }
        
        .results-section {
            display: none;
        }
        
        .image-container {
            text-align: center;
            margin-bottom: 35px;
            padding: 20px;
            background: #f8f9fa;
            border-radius: 20px;
        }
        
        .image-container img {
            max-width: 100%;
            max-height: 550px;
            border-radius: 15px;
            box-shadow: 0 10px 30px rgba(0,0,0,0.15);
            transition: transform 0.3s ease;
        }
        
        .image-container img:hover {
            transform: scale(1.02);
        }
        
        .results-list {
            background: linear-gradient(135deg, #f8f9fa 0%, #ffffff 100%);
            border-radius: 20px;
            padding: 30px;
            box-shadow: 0 4px 15px rgba(0,0,0,0.05);
        }
        
        .results-list h3 {
            color: #333;
            margin-bottom: 25px;
            font-size: 28px;
            font-weight: 700;
            text-align: center;
            padding-bottom: 15px;
            border-bottom: 3px solid #667eea;
        }
        
        .result-item {
            background: linear-gradient(to right, #ffffff 0%, #f8f9fa 100%);
            padding: 25px;
            margin-bottom: 18px;
            border-radius: 15px;
            border-left: 6px solid #667eea;
            box-shadow: 0 4px 12px rgba(0,0,0,0.08);
            transition: all 0.3s ease;
        }
        
        .result-item:hover {
            transform: translateX(8px);
            box-shadow: 0 6px 20px rgba(102, 126, 234, 0.15);
            border-left-color: #764ba2;
        }
        
        .result-item h4 {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
            font-size: 22px;
            margin-bottom: 12px;
            font-weight: 700;
        }
        
        .result-details {
            color: #555;
            font-size: 16px;
            line-height: 2;
        }
        
        .confidence-bar {
            background: #e8e8e8;
            height: 10px;
            border-radius: 10px;
            margin-top: 12px;
            overflow: hidden;
            box-shadow: inset 0 2px 4px rgba(0,0,0,0.1);
        }
        
        .confidence-fill {
            background: linear-gradient(90deg, #667eea 0%, #764ba2 100%);
            height: 100%;
            transition: width 0.8s cubic-bezier(0.4, 0, 0.2, 1);
            box-shadow: 0 0 10px rgba(102, 126, 234, 0.5);
        }
        
        .stats {
            display: flex;
            justify-content: space-around;
            margin-top: 25px;
            padding: 25px;
            background: white;
            border-radius: 15px;
            box-shadow: 0 4px 12px rgba(0,0,0,0.08);
        }
        
        .stat-item {
            text-align: center;
            padding: 15px;
            border-radius: 10px;
            transition: all 0.3s ease;
        }
        
        .stat-item:hover {
            background: #f8f9fa;
            transform: translateY(-3px);
        }
        
        .stat-value {
            font-size: 36px;
            font-weight: 800;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
        }
        
        .stat-label {
            color: #666;
            font-size: 14px;
            margin-top: 8px;
            font-weight: 500;
            text-transform: uppercase;
            letter-spacing: 0.5px;
        }
        
        /* Chatbot Sidebar */
        .chatbot-sidebar {
            background: white;
            border-radius: 20px;
            box-shadow: 0 15px 40px rgba(0,0,0,0.15);
            display: flex;
            flex-direction: column;
            overflow: hidden;
            border: 1px solid rgba(255,255,255,0.2);
        }
        
        .chatbot-header {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 25px;
            text-align: center;
            box-shadow: 0 4px 6px rgba(0,0,0,0.1);
        }
        
        .chatbot-header h3 {
            font-size: 20px;
            margin-bottom: 8px;
            font-weight: 600;
        }
        
        .chatbot-messages {
            flex: 1;
            overflow-y: auto;
            padding: 25px;
            background: linear-gradient(to bottom, #f8f9fa 0%, #ffffff 100%);
        }
        
        .chatbot-messages::-webkit-scrollbar {
            width: 6px;
        }
        
        .chatbot-messages::-webkit-scrollbar-track {
            background: #f1f1f1;
        }
        
        .chatbot-messages::-webkit-scrollbar-thumb {
            background: #667eea;
            border-radius: 3px;
        }
        
        .message {
            margin-bottom: 18px;
            padding: 14px 18px;
            border-radius: 18px;
            max-width: 85%;
            word-wrap: break-word;
            animation: slideIn 0.3s ease;
            line-height: 1.6;
            font-size: 14px;
        }
        
        @keyframes slideIn {
            from {
                opacity: 0;
                transform: translateY(10px);
            }
            to {
                opacity: 1;
                transform: translateY(0);
            }
        }
        
        .message.user {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            margin-left: auto;
            text-align: right;
            box-shadow: 0 2px 8px rgba(102, 126, 234, 0.3);
        }
        
        .message.bot {
            background: white;
            color: #333;
            border: 1px solid #e8e8e8;
            box-shadow: 0 2px 5px rgba(0,0,0,0.05);
            white-space: pre-line;
        }
        
        /* Better formatting for bot messages */
        .message.bot h1, .message.bot h2, .message.bot h3, .message.bot h4, .message.bot h5, .message.bot h6 {
            color: #667eea;
            margin: 10px 0 5px 0;
            font-weight: 600;
        }
        
        .message.bot ul, .message.bot ol {
            margin: 10px 0;
            padding-left: 20px;
        }
        
        .message.bot li {
            margin: 5px 0;
            line-height: 1.5;
        }
        
        .message.bot strong {
            color: #667eea;
            font-weight: 600;
        }
        
        .message.bot em {
            color: #764ba2;
            font-style: italic;
        }
        
        .message.bot p {
            margin: 8px 0;
            line-height: 1.6;
        }
        
        /* Format asterisk lists as proper bullet points */
        .message.bot {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
        }
        
        .chatbot-input {
            padding: 20px;
            border-top: 1px solid #e8e8e8;
            background: white;
            box-shadow: 0 -2px 10px rgba(0,0,0,0.05);
        }
        
        .chatbot-input input {
            width: 100%;
            padding: 14px 20px;
            border: 2px solid #e8e8e8;
            border-radius: 30px;
            outline: none;
            font-size: 14px;
            transition: all 0.3s ease;
        }
        
        .chatbot-input input:focus {
            border-color: #667eea;
            box-shadow: 0 0 0 3px rgba(102, 126, 234, 0.1);
        }
        
        @media (max-width: 1024px) {
            .container {
                grid-template-columns: 1fr;
                grid-template-rows: 1fr auto;
            }
            
            .chatbot-sidebar {
                height: 350px;
                order: 2;
            }
            
            .main-content {
                order: 1;
            }
        }
    </style>
</head>
<body>
    <div class="container">
        <!-- Main Content -->
        <div class="main-content">
            <div class="header">
                <h1>🍎 Fruit Recognition System</h1>
                <p>Upload an image to detect and classify fruits with AI</p>
            </div>
            
            <div class="upload-section" id="uploadSection">
                <div style="font-size: 64px; margin-bottom: 20px; position: relative; z-index: 1;">📸</div>
                <h3 style="margin-bottom: 15px; color: #333; font-size: 26px; font-weight: 700; position: relative; z-index: 1;">Upload Your Fruit Image</h3>
                <p style="color: #666; margin-bottom: 25px; font-size: 16px; position: relative; z-index: 1;">Supports: 🍎 Apple • 🍌 Banana • 🍇 Grape • 🥭 Mango</p>
                <input type="file" id="fileInput" accept="image/*" onchange="handleFileUpload(event)" style="display: none;">
                <button class="upload-btn" onclick="document.getElementById('fileInput').click()" style="position: relative; z-index: 1;">
                    📁 Choose File
                </button>
            </div>
            
            <div class="loading" id="loading">
                <div class="spinner"></div>
                <p style="color: #666;">Analyzing your image...</p>
            </div>
            
            <div class="results-section" id="resultsSection">
                <div class="image-container">
                    <img id="resultImage" src="" alt="Detected fruits">
                </div>
                
                <div class="results-list">
                    <h3>🎯 Detection Results</h3>
                    <div id="resultsList"></div>
                    
                    <div class="stats">
                        <div class="stat-item">
                            <div class="stat-value" id="totalDetected">0</div>
                            <div class="stat-label">Fruits Detected</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value" id="processingTime">0s</div>
                            <div class="stat-label">Processing Time</div>
                        </div>
                        <div class="stat-item">
                            <div class="stat-value" id="avgConfidence">0%</div>
                            <div class="stat-label">Avg Confidence</div>
                        </div>
                    </div>
                </div>
                
                <div style="text-align: center; margin-top: 30px;">
                    <button class="upload-btn" onclick="resetUpload()">
                        🔄 Upload Another Image
                    </button>
                </div>
            </div>
        </div>
        
        <!-- Chatbot Sidebar (Right Side) -->
        <div class="chatbot-sidebar">
            <div class="chatbot-header">
                <h3>🤖 Fruit Assistant</h3>
                <p style="font-size: 13px; opacity: 0.9;">Ask me about fruits!</p>
            </div>
            <div class="chatbot-messages" id="chatMessages">
                <div class="message bot">
                    👋 Hi! I'm your fruit recognition assistant. Upload an image to get started, or ask me about fruits, nutrition, storage, and varieties!
                </div>
            </div>
            <div class="chatbot-input">
                <input type="text" id="chatInput" placeholder="Type your message..." onkeypress="handleChatKeyPress(event)">
            </div>
        </div>
    </div>
    
    <script>
        // Format bot messages to handle markdown-like formatting
        function formatBotMessage(text) {
            // Convert **bold** to <strong>
            text = text.replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>');
            
            // Convert *italic* to <em>
            text = text.replace(/\*(.*?)\*/g, '<em>$1</em>');
            
            // Convert bullet points (• or *) to proper HTML lists
            const lines = text.split('\n');
            let formattedLines = [];
            let inList = false;
            
            for (let line of lines) {
                line = line.trim();
                
                // Check if line starts with bullet point
                if (line.match(/^[•*-]\s+/)) {
                    if (!inList) {
                        formattedLines.push('<ul>');
                        inList = true;
                    }
                    const listItem = line.replace(/^[•*-]\s+/, '');
                    formattedLines.push(`<li>${listItem}</li>`);
                } else {
                    if (inList) {
                        formattedLines.push('</ul>');
                        inList = false;
                    }
                    if (line) {
                        formattedLines.push(`<p>${line}</p>`);
                    }
                }
            }
            
            if (inList) {
                formattedLines.push('</ul>');
            }
            
            return formattedLines.join('');
        }
        
        async function handleFileUpload(event) {
            const file = event.target.files[0];
            if (!file) {
                console.log('No file selected');
                return;
            }
            
            console.log('File selected:', file.name, 'Size:', file.size, 'Type:', file.type);
            
            // Check file type
            if (!file.type.startsWith('image/')) {
                alert('Please select an image file (JPG, PNG, etc.)');
                return;
            }
            
            // Check file size (max 16MB)
            if (file.size > 16 * 1024 * 1024) {
                alert('File too large. Please select an image smaller than 16MB.');
                return;
            }
            
            // Show loading
            document.getElementById('uploadSection').style.display = 'none';
            document.getElementById('resultsSection').style.display = 'none';
            document.getElementById('loading').style.display = 'block';
            
            // Create form data
            const formData = new FormData();
            formData.append('file', file);
            
            console.log('Uploading file...');
            
            try {
                const response = await fetch('/api/detect', {
                    method: 'POST',
                    body: formData
                });
                
                console.log('Response status:', response.status);
                
                if (!response.ok) {
                    const errorText = await response.text();
                    console.error('Server error:', errorText);
                    throw new Error(`Server error: ${response.status} - ${errorText}`);
                }
                
                const data = await response.json();
                console.log('Response data:', data);
                
                if (data.success) {
                    displayResults(data);
                    addChatMessage(`✅ Detected ${data.total_detected} fruit(s) in your image!`, 'bot');
                } else {
                    console.error('Detection failed:', data);
                    alert('Detection failed: ' + (data.error || 'Unknown error'));
                    resetUpload();
                }
            } catch (error) {
                console.error('Upload error:', error);
                alert('Error processing image: ' + error.message);
                resetUpload();
            }
        }
        
        function displayResults(data) {
            // Hide loading, show results
            document.getElementById('loading').style.display = 'none';
            document.getElementById('resultsSection').style.display = 'block';
            
            // Display image
            document.getElementById('resultImage').src = data.image;
            
            // Display results
            const resultsList = document.getElementById('resultsList');
            resultsList.innerHTML = '';
            
            if (data.results.length === 0) {
                resultsList.innerHTML = '<p style="text-align: center; color: #666;">No fruits detected. Try another image!</p>';
            } else {
                data.results.forEach((result, index) => {
                    const resultItem = document.createElement('div');
                    resultItem.className = 'result-item';
                    resultItem.innerHTML = `
                        <h4>Detected: ${result.fruit_type}</h4>
                        <div class="result-details">
                            <strong>Classification:</strong> ${result.variety}<br>
                            <strong>Confidence:</strong> ${result.confidence}%
                        </div>
                        <div class="confidence-bar">
                            <div class="confidence-fill" style="width: ${result.confidence}%"></div>
                        </div>
                    `;
                    resultsList.appendChild(resultItem);
                });
            }
            
            // Update stats
            document.getElementById('totalDetected').textContent = data.total_detected;
            document.getElementById('processingTime').textContent = data.processing_time + 's';
            
            if (data.results.length > 0) {
                const avgConf = data.results.reduce((sum, r) => sum + r.confidence, 0) / data.results.length;
                document.getElementById('avgConfidence').textContent = Math.round(avgConf) + '%';
            } else {
                document.getElementById('avgConfidence').textContent = '0%';
            }
        }
        
        function resetUpload() {
            document.getElementById('uploadSection').style.display = 'block';
            document.getElementById('resultsSection').style.display = 'none';
            document.getElementById('loading').style.display = 'none';
            document.getElementById('fileInput').value = '';
        }
        
        async function sendChatMessage(message) {
            if (!message.trim()) return;
            
            // Add user message
            addChatMessage(message, 'user');
            
            // Clear input
            document.getElementById('chatInput').value = '';
            
            try {
                const response = await fetch('/api/chat', {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json'
                    },
                    body: JSON.stringify({ message: message })
                });
                
                const data = await response.json();
                addChatMessage(data.response, 'bot');
            } catch (error) {
                addChatMessage('Sorry, I encountered an error. Please try again.', 'bot');
            }
        }
        
        function addChatMessage(message, type) {
            const messagesDiv = document.getElementById('chatMessages');
            const messageDiv = document.createElement('div');
            messageDiv.className = `message ${type}`;
            
            if (type === 'bot') {
                // Format bot messages with proper HTML
                messageDiv.innerHTML = formatBotMessage(message);
            } else {
                messageDiv.textContent = message;
            }
            
            messagesDiv.appendChild(messageDiv);
            messagesDiv.scrollTop = messagesDiv.scrollHeight;
        }
        
        function handleChatKeyPress(event) {
            if (event.key === 'Enter') {
                const message = event.target.value;
                sendChatMessage(message);
            }
        }
    </script>
</body>
</html>
"""

if __name__ == "__main__":
    print("\n" + "="*60)
    print("🌐 Starting Fruit Recognition Web API with Gemini AI")
    print("="*60)
    print("📱 Web Interface: http://localhost:8000")
    print("🔗 API Docs: http://localhost:8000/docs")
    print("❤️ Health Check: http://localhost:8000/api/health")
    
    if not GEMINI_API_KEY:
        print("\n⚠️ IMPORTANT: Set GEMINI_API_KEY environment variable!")
        print("   Linux/Mac: export GEMINI_API_KEY='your-api-key-here'")
        print("   Windows: set GEMINI_API_KEY=your-api-key-here")
    
    print("="*60 + "\n")
    
    uvicorn.run(app, host="0.0.0.0", port=8000, log_level="info")
