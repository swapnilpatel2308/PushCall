# send_fcm.py

import json
import time
import requests
from google.oauth2 import service_account
from google.auth.transport.requests import Request

# 🔹 CONFIG
SERVICE_ACCOUNT_FILE = "ACCOUNT_FILE_PATH"   # path to your JSON
PROJECT_ID = "PROJECT_ID"               # from JSON
DEVICE_TOKEN = "MOBILE_TOKEN"           # from your pp

SCOPES = ["https://www.googleapis.com/auth/firebase.messaging"]

# 🔹 Token cache (in-memory)
access_token = None
token_expiry = 0


def get_access_token():
    global access_token, token_expiry

    # If token exists and not expired → reuse
    if access_token and time.time() < token_expiry:
        return access_token

    # Else generate new token
    credentials = service_account.Credentials.from_service_account_file(
        SERVICE_ACCOUNT_FILE, scopes=SCOPES
    )

    credentials.refresh(Request())

    access_token = credentials.token

    # expiry timestamp (minus buffer 60 sec)
    token_expiry = credentials.expiry.timestamp() - 60

    print("🔄 Generated new access token")

    return access_token


def send_fcm(caller_name, message):
    token = get_access_token()

    url = f"https://fcm.googleapis.com/v1/projects/{PROJECT_ID}/messages:send"

    headers = {
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json"
    }
    payload = {
      "message": {
        "token": DEVICE_TOKEN,
        "android": {
          "priority": "high"
        },
        "data": {
          "type": "fake_call",
          "name": caller_name,
          "message": message
        }
      }
    }


    response = requests.post(url, headers=headers, json=payload)

    print("\n📤 Response Status:", response.status_code)
    print("📨 Response Body:", response.text)


if __name__ == "__main__":
    print("=== Send Fake Call ===")

    caller_name = input("Enter Caller Name: ")
    message = input("Enter Message: ")

    send_fcm(caller_name, message)
