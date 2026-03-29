# PushCall

PushCall is a Flutter-based on-call alert app built to reduce the cost of traditional alerting platforms and paid notification APIs.

Instead of depending on expensive on-call alert services, this app lets you use normal internet connectivity and send a webhook or Firebase-triggered payload to a specific device. That payload simulates a fake incoming call, making the alert feel urgent and much harder to miss than a standard notification.

## Why It Exists

Most on-call alert platforms charge for critical alerting, escalation workflows, or phone-call style notifications. PushCall is designed as a lightweight alternative for teams or individuals who want more control over how alerts are delivered without paying for a full alerting platform.

Using PushCall, you can:

- send an alert to a particular mobile device over the internet
- simulate an incoming call for urgent on-call scenarios
- speak the alert payload so the user can hear the description immediately
- acknowledge the alert response from the device
- customize the complete on-call alert flow to match your own process

## How It Works

The app receives a push payload and opens a fake incoming call experience on the target device. When the alert is accepted, the message content can be spoken aloud so the user can quickly understand what happened without opening another app or reading a long notification first.

The alert can also be acknowledged, which makes it possible to build a response workflow around the alert lifecycle.

## Benefits

- lower cost compared to many paid on-call notification services
- customizable alert delivery and acknowledgement flow
- simple internet-based delivery model
- urgent call-style alerting experience for high-visibility incidents

## Summary

PushCall helps save money on on-call alerts while giving you the flexibility to design your own alerting and acknowledgement process.
