# Play Console — Data safety answers (Rebuild City)

Source for the SDK data types: Google's [Play data disclosure for the Google Mobile Ads SDK](https://developers.google.com/admob/android/privacy/play-data-disclosure) (checked 2026-10-22; re-check when you change the SDK version). The game itself collects nothing; everything below comes from AdMob.

## Overview questions
| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | **Yes** (through the Google Mobile Ads SDK) |
| Is all of the user data collected by your app encrypted in transit? | **Yes** (SDK traffic uses HTTPS) |
| Do you provide a way for users to request that their data be deleted? | **No** — we store no user data on any server (local save only). Select "No" and explain: data is held only on the device. |
| Account creation | None |

## Data types
| Play category | Data type | Collected | Shared | Optional? | Purposes |
|---|---|---|---|---|---|
| Location | Approximate location (derived from IP address) | Yes | Yes (Google) | No | Advertising or marketing; Fraud prevention, security, and compliance; Analytics |
| App activity | App interactions (taps, ad views, app launches) | Yes | Yes (Google) | No | Advertising or marketing; Analytics; Fraud prevention |
| App info and performance | Diagnostics (crash logs / performance) | Yes | Yes (Google) | No | Analytics; Fraud prevention |
| Device or other IDs | Device or other IDs (Android advertising ID, app set ID) | Yes | Yes (Google) | No | Advertising or marketing; Analytics; Fraud prevention |

Not collected by the app or SDK in this version: name, email, address, phone, precise location, contacts, photos/videos, audio, files, calendar, health, financial info, messages, web browsing, search history.

## Other declarations
- **Ads:** "Contains ads" = **Yes**.
- **Target audience:** 13+ / general audience; do **not** opt into the Designed for Families program (that program restricts which ad SDKs may be used).
- **Content rating questionnaire:** no violence, no gambling, no user-generated content, no purchases → expect "Everyone".
- **Privacy policy URL:** `https://youapp2026-a11y.github.io/privacy.html` (the page is `site/privacy.html`, English/Arabic/Turkish; contact: developer zirave, youapp2026@gmail.com).
- If you later add analytics, crash reporting or in-app purchases, update this form and the policy.
