# Google Play Console — Data Safety Answers (Zero Oversight)

**Application**: Zero Oversight (`com.zirave.zerooversight`)  
**AdMob SDK Version**: `google_mobile_ads: ^5.1.0`  
**Official SDK Reference**: Google's [Play data disclosure for the Google Mobile Ads SDK](https://developers.google.com/admob/android/privacy/play-data-disclosure).  
**Core Rule**: The game itself collects and transmits **nothing** to our own servers. All data disclosed below originates strictly from the integrated Google Mobile Ads SDK.

---

## 1. Overview Questions

| Question | Answer | Notes |
| :--- | :--- | :--- |
| **Does your app collect or share any of the required user data types?** | **Yes** | Through Google Mobile Ads SDK only |
| **Is all of the user data collected by your app encrypted in transit?** | **Yes** | All SDK network communication uses secure HTTPS |
| **Do you provide a way for users to request that their data be deleted?** | **No** | No user account or remote database exists; save data is stored solely on the user's physical device |
| **Account creation requirement** | **None** | No sign-up, login, or social authentication |

---

## 2. Disclosed Data Types

| Category | Data Type | Collected | Shared | Optional? | Purposes |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **Location** | Approximate location (derived from IP address) | **Yes** | **Yes** (Google) | No | Advertising or marketing; Analytics; Fraud prevention, security, and compliance |
| **App activity** | App interactions (ad views, taps, launches) | **Yes** | **Yes** (Google) | No | Advertising or marketing; Analytics; Fraud prevention |
| **App info and performance** | Diagnostics (crash logs, performance vitals) | **Yes** | **Yes** (Google) | No | Analytics; Fraud prevention |
| **Device or other IDs** | Device identifiers (Android advertising ID, app set ID) | **Yes** | **Yes** (Google) | No | Advertising or marketing; Analytics; Fraud prevention |

### Data Types NOT Collected by Zero Oversight or SDK:
- **Personal info**: Name, email address, user IDs, address, phone number, race, political/religious beliefs, sexual orientation.
- **Financial info**: Credit/debit card numbers, purchase history, bank info.
- **Health & Fitness**: Health or fitness info.
- **Messages / Audio / Photos / Videos**: No access to messages, camera, microphone, or media files.
- **Files & Docs**: No external file storage read/write.
- **Calendar / Contacts**: No contact list access.
- **Web Browsing**: No in-app browser history.

---

## 3. Other Declarations in Play Console

- **Advertising Declaration**: "Does your app contain ads?" &rarr; **Yes**.
- **Advertising ID Declaration**: "Does your app use an advertising ID?" &rarr; **Yes** (Used by Google Mobile Ads SDK for advertising and analytics).
- **Target Audience & Content**:
  - Target age group: **13 and older** (General audience).
  - Designed for Families: **No** (Do not opt into Designed for Families to avoid restricted ad networks).
- **Content Rating (IARC)**: Everyone / PEGI 3 (No violence, no profanity, no gambling, no simulated betting).
- **Privacy Policy URL**: Hosted on GitHub Pages: `https://youapp2026-a11y.github.io/privacy.html` (or project repo URL).

