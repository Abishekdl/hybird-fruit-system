# Firebase Configuration

## 📁 Place google-services.json Here

After downloading `google-services.json` from Firebase Console, place it in this directory:

```
android/
└── app/
    ├── google-services.json  ← PUT FILE HERE
    ├── build.gradle
    └── src/
```

## ✅ Correct Location

The file should be at:
```
fruit_recognition_app/android/app/google-services.json
```

## ❌ Wrong Locations

NOT here:
- `android/google-services.json` (too high)
- `android/app/src/google-services.json` (too deep)
- Root folder

## 🔍 How to Verify

After placing the file, you should see it when you run:
```bash
ls android/app/
```

Output should include:
```
google-services.json
```

## 📝 File Content

The file should look like:
```json
{
  "project_info": {
    "project_number": "...",
    "project_id": "fruitai-...",
    ...
  },
  "client": [
    {
      "client_info": {
        "mobilesdk_app_id": "...",
        "android_client_info": {
          "package_name": "com.example.fruit_recognition_app"
        }
      },
      ...
    }
  ]
}
```

## ⚠️ Important

- Don't commit this file to public repositories
- Each Firebase project has a unique file
- Package name must match: `com.example.fruit_recognition_app`
