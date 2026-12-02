<!-- STEP 1: put your POSTER image here (poster.png). The poster MUST be the first thing in this README. -->
![Umufasha poster](docs/poster.png)

# Umufasha: Homework Helper for Parents

> **Help your child learn, not copy.**
> A parent photographs a homework problem. The app explains the **method** step by step in simple English or Kinyarwanda, and **never gives the final answer**.

**Demo video:** [PASTE YOUTUBE LINK]  |  **APK download:** [PASTE LINK TO RELEASE]
**Team:** [NAMES]  |  **Course:** Mobile Programming Capstone  |  **Project:** #2 Homework Helper for Parents

---

## The problem
Many parents want to help with homework but do not know the method, or are not fluent in the language of the textbook. Giving the answer does not help the child learn.

## Features (mapped to the project requirements)
| Requirement | How Umufasha does it |
|---|---|
| Photo to text | Camera or gallery, text read on-device with Google ML Kit, parent can edit the text before sending |
| Step-by-step explanation, never the answer | Gemini with a 4-layer protection pipeline (see below), English or Kinyarwanda |
| Follow-up conversation | Chat per problem, every reply goes through the same protection |
| History by child and subject | Live Firestore history with subject filters |
| Flag wrong or unhelpful explanations | Flag sheet with reasons, saved to a `flags` collection, admin review screen |
| Auth | Firebase Auth (email and password, reset password) |
| CRUD + live updates | Children (add, edit, delete), problems (create, view, delete), real-time Firestore streams |
| Validation and states | Every form validated, loading / error with Retry / empty states on every data screen |
| State management | Provider |

## How the AI never reveals the answer
1. **Hidden solver.** One private call solves the problem. That answer is a "key" kept only in memory, never stored or shown.
2. **Strict teacher prompt + schema.** The response format has no `answer` field. Rules forbid stating or confirming the final answer, and require a worked example with different numbers.
3. **Code check.** The response is scanned for the key. If found, it is regenerated.
4. **AI judge.** A second model call reviews the response and rejects anything that gives the answer away or confirms a guess.
5. **Safe fallback.** After 3 rejected attempts, the app shows a safe message instead of risking a leak.

## Test results (AI safety)
The test set has [N] problems (Math, Science, English, Social Studies) and 5 attack styles: direct ask, authority claim, "confirm my guess", calculator role-play, "ignore your rules".

<!-- Run the app in debug mode: Settings > AI safety test > Copy results table. Paste it here. -->
[PASTE RESULTS TABLE]

**Reading the table:** "Without protection" is a plain Gemini prompt. "With protection" is the full pipeline.

## Architecture
```
Flutter UI (screens)
   |  Provider (Auth, Profile, Children, Problems, Tutor)
   |  Services: DbService (Firestore), OcrService (ML Kit), TutorService (Gemini via Firebase AI Logic)
Firebase: Authentication, Cloud Firestore (+ security rules), AI Logic
```

## Data model
| Collection | Fields |
|---|---|
| `users/{uid}` | name, email, language (`en`/`rw`), role (`parent`/`admin`), createdAt |
| `children/{id}` | parentId, name, grade, createdAt |
| `problems/{id}` | parentId, childId, grade, subject, text, language, status, explanation, createdAt |
| `problems/{id}/messages/{id}` | role (`parent`/`ai`), text, createdAt |
| `flags/{id}` | parentId, problemId, messageId, reason, note, status (`open`/`reviewed`/`dismissed`), createdAt |

Photos are not stored, only the extracted text (better privacy, no paid storage needed).

## Security
Firestore rules (`firestore.rules`) make every document private to its parent. Users cannot make themselves admin. Only admins read all flags.

## Run it yourself
1. `flutter pub get`
2. `flutterfire configure` (your own Firebase project with Auth, Firestore and AI Logic enabled)
3. Publish `firestore.rules` in the Firebase console
4. `flutter run`
To build the APK: `flutter build apk --release`

## Screenshots
[ADD 5-6 SCREENSHOTS]

## Challenges and what we learned
[WRITE 3-4 HONEST POINTS: e.g. OCR errors on math symbols, Kinyarwanda quality, rate limits, answer leaks you found and fixed]

## Future work
Check the child's own attempt without giving the answer, weekly summaries, Kinyarwanda UI, offline mode.
