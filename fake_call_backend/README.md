# 📱 Push Notification Test App (FastAPI + FCM)

## 🚀 Setup Instructions

### 1. Install Dependencies

Install all required Python packages using:

```bash
pip install -r requirements.txt
```

This will install the necessary dependencies for:

* Running the FastAPI server
* Executing the test script to send push notifications

---

## ▶️ Running the FastAPI Server

Start the FastAPI server using the following command:

```bash
uvicorn main:app --host 0.0.0.0 --port 8000
```

Once the server is running, it will be publicly accessible (ensure proper networking or tunneling if needed).

---

## 🔑 Register Device Token

* Open the mobile app and retrieve the device token.
* Send or access the token via the `/token` endpoint exposed by the FastAPI server.

---

## ⚙️ Configure FCM Script

Update the following values in `send_fcm.py`:

* `DEVICE_TOKEN` → Token received from your mobile app
* `SERVICE_ACCOUNT_FILE` → Path to your Firebase service account JSON
* `PROJECT_ID` → Your Firebase project ID

---

## 📡 Send Test Notification

Run the script to send a test push notification:

```bash
python send_fcm.py
```

If everything is configured correctly, a test notification will be delivered to the registered mobile device.

---

## ✅ Summary

1. Install dependencies
2. Run FastAPI server
3. Get device token from app
4. Configure `send_fcm.py`
5. Run script to send notification

---

🎯 You are now ready to test push notifications using FCM!
