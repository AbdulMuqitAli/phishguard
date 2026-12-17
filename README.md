# 🛡️ PhishGuard — Next-Gen Phishing Threat Intelligence & Security Platform

> **Mobile Application Development (MAD) Semester Project**

---

## 👥 Project Team & Credits

| Role | Student Name | Registration Number |
| :--- | :--- | :--- |
| **Group Leader** | **Abdul Muqit Ali** | `FA24-BCS-432` |
| **Member 2** | **Abu Bakar Javed** | `FA24-BCS-429` |
| **Member 3** | **Abdur Rehman** | `FA24-BCS-431` |

---

## 📌 Executive Summary

**PhishGuard** is an advanced cross-platform mobile security application built using **Flutter**, **Android Native (Kotlin)**, **SQLite**, and **Firebase**. It provides real-time threat intelligence and link security to protect smartphone users against phishing scams, malicious URLs, credential harvesting, and suspicious link redirects.

Unlike conventional security tools that force users to navigate away from their active applications, PhishGuard features an **invisible background share-intent interceptor**, an **11-factor heuristic threat engine**, **on-device ML Kit OCR link extraction**, a **live camera QR scanner**, **scheduled periodic updates**, and an **offline-first relational database**.

---

## 🚨 Problem Statement vs. The PhishGuard Solution

### The Threat Landscape
* **3.4 Billion+** malicious phishing emails and SMS messages are distributed worldwide every day.
* Cybercriminals actively exploit QR code scams (**Quishing**), Internationalized Domain Name (IDN) Punycode visual homographs (`xn--`), raw IP hosts, shortened URLs (`bit.ly`), and fake banking portals to steal user credentials and financial details.

### The PhishGuard Solution
* PhishGuard inspects and evaluates web links **before** user navigation. 
* It calculates a mathematical **Risk Score (0–100)** and security verdict (`Safe`, `Suspicious`, or `Phishing`) across 11 layered heuristic risk indicators without interrupting active user workflows.

---

## ✨ Key Features & Capabilities

### 1. 🛡️ Multi-Vector Link Capture (4 Input Channels)
* **Silent System-Wide Share Interception:** Share any link directly from Gmail, WhatsApp, SMS, or Chrome. PhishGuard's native Android background receiver (`ShareReceiverActivity`) analyzes the link in 0ms without opening the main app UI, keeping you inside your active application while pushing a high-priority threat alert notification.
* **Live Camera QR Scanner:** Decodes physical QR codes safely before navigating to unknown target servers.
* **On-Device ML Kit OCR:** Extracts embedded web URLs from physical posters, screenshots, and printed documents using Google ML Kit Optical Character Recognition.
* **Manual & Batch Link Analysis:** Inspect single URLs or bulk-analyze lists of up to 20 links simultaneously.

### 2. 🧠 11-Factor Heuristic Threat Engine
Calculates real-time risk scores (0–100) using multi-layered structural security indicators:
1. **TLS / HTTPS Protocol Audit:** Detects unencrypted HTTP plaintext connections.
2. **Raw IP Host Identification:** Flags direct IP address URLs targeting DNS reputation bypasses.
3. **Punycode / IDN Visual Homograph Spoofing (`xn--`):** Unmasks character replacement attacks.
4. **Credential Harvesting Keywords:** Audits sensitive auth/financial keywords (`login`, `bank`, `verify`, `wallet`).
5. **Excessive Subdomain Nesting:** Identifies deep subdomain hierarchies masking root domains.
6. **Obfuscated URL Shorteners:** Traces `bit.ly`, `tinyurl.com`, `t.co`, and unmasks landing targets.
7. **User-Info `@` Symbol Bypasses:** Detects browser redirection exploits.
8. **Non-Standard Network Ports:** Flags rogue non-standard server ports.
9. **Open Redirect Parameters:** Identifies query string parameters (`redirect=`, `url=`, `next=`).
10. **High-Risk Suspicious TLDs:** Evaluates abusive disposable top-level domains (`.xyz`, `.tk`, `.click`, `.top`).
11. **User Whitelist / Blacklist Overrides:** Custom personal domain rules engine.

### 3. 🔄 Scheduled Link Updates Queue
* Flag critical links for automated background re-analysis.
* Configure auto-reanalysis frequencies (**Manual**, **Every 24 Hours**, **Every 7 Days**).
* Trigger on-demand batch re-scans with summary notification alerts.

### 4. 📶 Offline-First Architecture & Dual Sync
* Operates 100% offline using a local **SQLite** database (`link_analyzer.db`).
* Background sync queue automatically synchronizes scan records with **Firebase Cloud Firestore** when internet connectivity is restored.

### 5. 📊 SOC Security Dashboard & PDF Export
* Interactive visual risk charts and threat telemetry graphs using `fl_chart`.
* Export formal, printable **PDF Security Audit Reports** and shareable QR codes.
* Secured with Android **Biometric Authentication** (Fingerprint / Face ID).

---

## ⚙️ System Architecture

```text
┌─────────────────────────────────────────────────────────────────┐
│                        INPUT VECTORS                            │
│  Gmail System Share • Live Camera QR • Image OCR • Manual Text  │
└────────────────────────────────┬────────────────────────────────┘
                                 │
                                 ▼
┌─────────────────────────────────────────────────────────────────┐
│                11-FACTOR HEURISTIC THREAT ENGINE                │
│    HTTPS • IP Host • Punycode • Keywords • Subdomains • TLDs    │
└────────────────────────────────┬────────────────────────────────┘
                                 │
                 ┌───────────────┴───────────────┐
                 ▼                               ▼
┌─────────────────────────────────┐   ┌───────────────────────────┐
│     LOCAL SQLITE DATABASE       │   │  FIREBASE CLOUD FIRESTORE │
│  Offline Storage & Sync Queue   │ ◄─┼─► Cloud Backup & Sync     │
└─────────────────────────────────┘   └───────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────────┐
│                    ALERTS & AUDIT EXPORTS                       │
│    Local Notifications • SOC Dashboard • PDF Security Reports   │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🛠️ Technology Stack & Dependencies

| Category | Technology / Package | Version / Description |
| :--- | :--- | :--- |
| **Framework** | Flutter / Dart | `^3.13.2` Cross-platform UI engine |
| **Native Integration** | Kotlin / MethodChannel | Android background `ShareReceiverActivity` & Intent Binding |
| **State Management** | GetX (`get`) | `^4.7.3` Reactive state management & route navigation |
| **Local Database** | SQLite (`sqflite`) | `^2.4.2` Relational local database engine |
| **Cloud Infrastructure** | Firebase Auth & Firestore | `firebase_auth ^7.1.0`, `cloud_firestore ^7.2.0` |
| **Machine Learning** | Google ML Kit OCR | `google_mlkit_text_recognition ^0.13.0` |
| **Camera & Barcode** | Mobile Scanner | `mobile_scanner ^6.0.4` |
| **Security & Hardware**| Local Auth | `local_auth ^2.3.0` Biometric Fingerprint/Face ID |
| **Notifications** | Local Notifications | `flutter_local_notifications ^18.0.1` |
| **Data Visualization** | FL Chart | `fl_chart ^0.70.2` Interactive security graphs |
| **PDF Generation** | PDF & Printing | `pdf ^3.11.3`, `printing ^5.14.2` |

---

## 📁 Project Structure

```text
lib/
├── controllers/          # GetX Authentication & State Controllers
│   └── auth_controller.dart
├── database/             # SQLite Relational Database Engine & Helpers
│   ├── database_schema.dart
│   └── db_helper.dart
├── helpers/              # Formatting & Link Scoring Utilities
│   └── link_helpers.dart
├── models/               # Data Models (ScanRecord, RiskSignal, DomainRule, etc.)
│   ├── link_analysis_model.dart
│   ├── notification_event_model.dart
│   ├── security_models.dart
│   └── student_model.dart
├── routes/               # Named Navigation Routes & Custom Page Transitions
│   ├── custom_transitions.dart
│   └── route_names.dart
├── services/             # Core Services & Heuristic Threat Engine
│   ├── auth_service.dart
│   ├── firestore_service.dart
│   ├── notification_service.dart
│   ├── sync_service.dart
│   └── threat_intelligence_engine.dart
├── theme/                # Cyber Dark & Light Theme Styling Tokens
│   └── app_theme.dart
├── views/                # Application Screens & SOC Command Center
│   ├── about_screen.dart
│   ├── analyze_batch_screen.dart
│   ├── analyze_link_screen.dart
│   ├── batch_history_screen.dart
│   ├── batch_pdf_report_screen.dart
│   ├── batch_report_screen.dart
│   ├── dashboard_screen.dart
│   ├── domain_rules_screen.dart
│   ├── forgot_password_screen.dart
│   ├── link_history_screen.dart
│   ├── link_report_screen.dart
│   ├── login_screen.dart
│   ├── notification_screen.dart
│   ├── ocr_screen.dart
│   ├── pdf_report_screen.dart
│   ├── profile_screen.dart
│   ├── qr_scanner_screen.dart
│   ├── register_screen.dart
│   ├── scan_details_screen.dart
│   ├── security_analytics_screen.dart
│   ├── settings_screen.dart
│   ├── splash_screen.dart
│   ├── threat_reports_screen.dart
│   └── update_screen.dart
├── widgets/              # Reusable UI Widgets, Gauge Displays & Dialogs
│   ├── app_drawer.dart
│   ├── app_scaffold.dart
│   ├── input_modules.dart
│   ├── qr_generator_dialog.dart
│   └── score_gauge.dart
└── main.dart             # Application Entry Point & MethodChannel Handler
```

---

## 🚀 Getting Started & Installation

### Prerequisites
* **Flutter SDK:** Version `3.13.2` or higher
* **Android Studio:** Jellyfish / Koala or newer with Android SDK 34+
* **Java Development Kit:** JDK 17
* **Physical Android Device / Emulator:** Android 8.0 (API Level 26) or higher

### Step-by-Step Installation

1. **Clone the Repository:**
   ```bash
   git clone https://github.com/your-username/phishguard.git
   cd phishguard
   ```

2. **Install Flutter Dependencies:**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase (Optional for Cloud Backup):**
   Place your project's `google-services.json` inside the `android/app/` directory.

4. **Run the Application:**
   Connect your physical Android device or launch an emulator, then execute:
   ```bash
   flutter run
   ```

5. **Build APK for Release:**
   ```bash
   flutter build apk --release
   ```

---

## 📜 License & Copyright

Developed for the **Mobile Application Development (MAD)** Course Semester Project.  
© 2025 **PhishGuard Team** (Abdul Muqit Ali, Abu Bakar Javed, Abdur Rehman). All rights reserved.
