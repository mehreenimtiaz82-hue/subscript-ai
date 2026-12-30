# Subscript AI: test plan
Fill in Result (Pass/Fail), date and a screenshot. Nothing is "Pass" until you have run it.

## Setup (from the start)
1. `flutter pub get`
2. `npm --prefix ai-backend install` and `npm --prefix rules-test install firebase @firebase/rules-unit-testing`
3. Sign up in the app with `yourname+test@gmail.com` and verify the email.
4. Load test data (PowerShell):
   `$env:TEST_EMAIL="yourname+test@gmail.com"; $env:TEST_PASSWORD="..."; node rules-test/seed.mjs`

## 1. Unit and widget tests
| Command | Covers | Result |
|---|---|---|
| `flutter test` | dates, totals, email parser, onboarding, error text, screen sizes | |
| `npm --prefix ai-backend test` | login check, limits, calculations | |

## 2. Integration tests
| Command | Covers | Result |
|---|---|---|
| `firebase.cmd emulators:exec --only firestore --project demo-subscript --config firebase.rules.json "node --test rules-test/rules.test.mjs"` | app rules with database | |
| `flutter test integration_test/app_test.dart --dart-define=TEST_EMAIL=... --dart-define=TEST_PASSWORD=...` (phone connected, logged out) | login, add, delete on device | |

## 3. System tests (installed release APK)
| ID | Steps | Expected | Result |
|---|---|---|---|
| S1 | Open app | Animated splash, 3 onboarding slides | |
| S2 | Sign up, verify, log in | Home opens | |
| S3 | Forgot password | Email arrives, new password works | |
| S4 | Continue with Google | Signed in | |
| S5 | Add, edit, search, filter, delete | Lists and totals update | |
| S6 | Calendar, Analytics, History | Match the records | |
| S7 | Ask monthly total | Matches Subs records | |
| S8 | "Help me cancel Netflix" | Official link; record changes only after Yes | |
| S9 | Test reminder | Notification arrives | |
| S10 | Report, rate, copy data | Saved in Firestore / copied | |
| S11 | Gmail scan (test user) | Suggestions or "none found" | |
| S12 | Plans preview | Labelled mockup, success and failure screens | |
| S13 | Delete test account | Records and login removed | |
| S14 | Website links, contact form, /abc | Work; custom 404 | |

## 4. Responsiveness and reliability
| Test | Expected | Result |
|---|---|---|
| Small and large phone, large system font, rotate | No cut-off or overflow | |
| Airplane mode: open, add, ask AI | Cached data, clear errors, syncs later | |
| Close and reopen; restart phone | Stays logged in, reminders remain | |
| `adb shell monkey -p com.mehreen.subscript_ai --throttle 300 -v 500` (test account) | No crash | |

## 5. Security
| Test | Expected | Result |
|---|---|---|
| Rules tests | Other users are refused | |
| `curl.exe -i -X POST <worker>/chat -d "{}"` | 401 | |
| More than 5 AI messages in a minute | Limit message | |
| `npm --prefix ai-backend audit` | No high or critical issues | |
| `git log --all --oneline -- "*.dev.vars" "*.jks" "*key.properties"` | Prints nothing | |

## 6. Performance (record the numbers)
| Test | How | Result |
|---|---|---|
| Start-up time | `flutter run --profile --trace-startup`, see `build/start_up_info.json` | |
| Scrolling | `flutter run --profile`, DevTools Performance | |
| AI reply time | Time 5 questions, note the average | |
| APK size | File properties | |
