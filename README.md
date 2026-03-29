# 📞 PushCall – Fake Call Alert App (Flutter + FastAPI + FCM)

## 🚀 Overview

**PushCall** is a smart alerting application that simulates real incoming phone calls using push notifications — without relying on expensive third-party calling APIs.

💡 Traditional on-call alerting tools are often costly and complex. This project provides a **lightweight, internet-based alternative** that mimics real call behavior, including:

* 📲 Incoming call UI simulation
* 🔔 Ringtone playback
* 🗣️ Voice message playback after answering
* ✅ Alert acknowledgment from the app

---

## 🎯 Key Features

* 🔥 **No paid calling APIs required**
* 📡 Works entirely over internet using **Firebase Cloud Messaging (FCM)**
* 📞 Simulates real incoming call experience
* 🗣️ Plays predefined voice message on answer
* ✅ User can acknowledge alerts (like real on-call systems)
* ⚡ Fast, lightweight, and developer-friendly

---

## 🏗️ Project Structure

```bash id="projstruct"
.
├── fake_call_app/        # Flutter mobile application
├── fake_call_backend/   # FastAPI backend server
    ├── send_fcm.py          # Script to trigger test alerts
└── README.md
```

---

## 📱 Mobile App Setup (Flutter)

### Step 1: Navigate to app directory

```bash id="navapp"
cd fake_call_app
```

### Step 2: Configure Firebase

* Add your Firebase configuration:

  * `google-services.json` (Android)
* Enable **Firebase Cloud Messaging**

---

### Step 3: Build & Run App

```bash id="runapp"
flutter clean && flutter pub get && flutter run -v
```

---

## ⚙️ Backend Setup (FastAPI)

### Step 1: Navigate to backend directory

```bash id="navbackend"
cd fake_call_backend
```

### Step 2: Install dependencies

```bash id="installbackend"
pip install -r requirements.txt
```

---

### Step 3: Run server

```bash id="runbackend"
uvicorn main:app --host 0.0.0.0 --port 8000
```

---

## 🔑 Device Registration Flow

1. Open the mobile app
2. App generates an **FCM device token**
3. Token is sent to backend (`/token` endpoint)
4. Backend stores the token for sending alerts

---

## 📡 Send Test Alert

Update `send_fcm.py` with:

```python id="configexample"
DEVICE_TOKEN = "your_device_token_here"
SERVICE_ACCOUNT_FILE = "path/to/serviceAccount.json"
PROJECT_ID = "your_project_id"
```

Then run:

```bash id="sendalert"
python send_fcm.py
```

---

## 📞 How It Works (Example Flow)

1. Backend sends push notification via FCM
2. App receives notification
3. Incoming call UI is triggered
4. Ringtone starts playing
5. User answers the call
6. Predefined voice message is played
7. User acknowledges the alert

---

## 💡 Example Use Cases

* 🚨 DevOps alerting (server down, high CPU, etc.)
* 🔔 Personal reminder system (call yourself reminders)
* 🧠 Smart alert automation (AI-triggered alerts)
* 🏢 Lightweight alternative to PagerDuty / Opsgenie

---

## 🧪 Testing Workflow

```text id="testflow"
1. Run backend
2. Run mobile app
3. Capture device token
4. Configure send_fcm.py
5. Trigger alert
6. Receive simulated call on phone
```

---

## 📸 Screenshots
![11](https://github.com/user-attachments/assets/2161b872-0212-4dd9-adec-bcbbe9574df1)
![12](https://github.com/user-attachments/assets/161c0629-1038-48bf-a7a1-af8cb9a8aa70)
![13](https://github.com/user-attachments/assets/8906ffe7-321d-4791-a77d-221220f8f499)

---

## 🔮 Future Improvements

* 📅 Scheduled alerts
* 🤖 AI-based alert prioritization
* 🌐 Web dashboard for alert management
* 🔁 Retry & escalation system
* 📊 Analytics & logs

---

## 🤝 Contributing

I am continuously improving this project 🚀
If you have suggestions, ideas, or feedback feel free to reach out!

📧 **Email:** [patelswapnil2308@gmail.com](mailto:patelswapnil2308@gmail.com)

---

## ⭐ Support

If you like this project, consider giving it a ⭐ on GitHub!

---
