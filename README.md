# 🍎 Fruit Recognition System

An AI-powered fruit recognition system with web interface, mobile app, and chatbot integration using Swin Transformer and YOLO models.

## 🚀 Features

### Web Application (fast_api.py)
- Image upload and fruit detection
- Real-time AI predictions with confidence scores
- Google Gemini AI chatbot integration
- Modern gradient UI with statistics dashboard
- Support for 4 fruit types: Apple, Banana, Grape, Mango

### Mobile App (fruit_recognition_app/)
- Flutter-based cross-platform mobile app
- Camera capture and gallery selection
- Real-time fruit recognition
- AI chatbot assistant
- Beautiful gradient UI matching web design

### AI Models
- **Swin Transformer**: Deep learning model for accurate classification
- **YOLO**: Object detection for fruit localization
- **Hybrid System**: Combines both models for optimal results

## 🛠️ Setup

### Backend Setup

1. Create virtual environment:
```bash
python -m venv venv
venv\Scripts\activate  # Windows
```

2. Install dependencies:
```bash
pip install fastapi uvicorn opencv-python numpy torch torchvision
pip install google-generativeai pillow
```

3. Run web application:
```bash
python fast_api.py
```



### Mobile App Setup

1. Navigate to Flutter app:
```bash
cd fruit_recognition_app
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

See `fruit_recognition_app/README.md` for detailed mobile setup.

## 📊 Model Information

⚠️ **IMPORTANT: Model Files Required**

The model files are **NOT included** in this repository due to their large size. You must add them manually for the app to work:

### Required Model Files:

1. **Swin Transformer Model**
   - Location: `swin_small_results/swin_small_best.pt`
   - Description: Trained Swin Transformer model for fruit classification
   - Format: PyTorch (.pt)
   - Note: A dummy placeholder file is included, replace it with your trained model

2. **YOLO Model**
   - Location: `yolo/` directory
   - Description: YOLO model weights for fruit detection
   - Format: PyTorch (.pt) or YOLO weights
   - Note: Add your YOLO model files to this directory

### Without these models, the application will not function properly!

**Model Details:**
- **Swin Transformer**: Small variant trained on fruit dataset
- **Supported Classes**: 4 fruit types (Apple, Banana, Grape, Mango)
- **Training Results**: Metrics available in `swin_small_results/training_summary.json`


## 📝 Notes

- **Model files (*.pt) are NOT included** - You must add your trained models to run the app
- Dummy placeholder files are provided to show required file structure
- Test images folder contains sample images for testing
- Firebase configuration files are excluded for security
- Virtual environment and build files are gitignored

## ⚙️ Before Running

1. ✅ Add your trained Swin model to `swin_small_results/swin_small_best.pt`
2. ✅ Add your YOLO model files to `yolo/` directory
3. ✅ Configure Firebase credentials (if using mobile app)
4. ✅ Install all dependencies
5. ✅ Run the application

## 🤖 Technologies

- **Backend**: FastAPI, Python
- **AI/ML**: PyTorch, Swin Transformer, YOLO
- **Frontend**: HTML, CSS, JavaScript
- **Mobile**: Flutter, Dart
- **AI Assistant**: Google Gemini AI
- **Computer Vision**: OpenCV

## 📱 Supported Platforms

- Web browsers (Chrome, Firefox, Safari, Edge)
- Android devices
- iOS devices (with proper setup)

## 🔐 Security

- Firebase credentials excluded from repository
- API keys should be stored in environment variables
- CORS configured for development (update for production)

## 📄 License

This project is for educational and research purposes.
