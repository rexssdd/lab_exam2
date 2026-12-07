# To-Do List (Flutter + Firebase Firestore)

## Objective

A single-page mobile To-Do application that demonstrates Firestore Create,
Read, Update, and Delete operations. The task list listens to a Firestore
snapshot stream, so changes appear automatically.

## Firebase setup

1. In Firebase project `labexam2-690e4` (display name `LabExam2`), register the
   Android app with application ID `com.example.lab_exam2`.
2. Download its `google-services.json` and place it in `android/app/`. The
   Google Services Gradle plugin is applied automatically when that file is
   present. For iOS, add `GoogleService-Info.plist` to the `ios/Runner` target
   in Xcode.
3. This app calls `Firebase.initializeApp()` and uses the native platform
   configuration. If you instead use FlutterFire CLI, run `flutterfire
   configure` for project `labexam2-690e4` and update `main()` to pass
   `options: DefaultFirebaseOptions.currentPlatform` from the generated
   `firebase_options.dart`.
4. In the Firebase console, create a Cloud Firestore database and configure
   Firestore Security Rules to allow the intended users to read and write tasks.
   Do not use open/test rules for a deployed application.
5. Run `flutter pub get`, then `flutter run`. If Firebase initialization fails,
   the app shows the initialization error instead of silently using local data.

## Firestore structure

The app stores records in the `tasks` collection:

| Field | Type | Purpose |
| --- | --- | --- |
| `title` | string | Task text |
| `createdAt` | Firestore timestamp | Creation time used to display oldest tasks first |

Firestore generates each document ID. The app does not require an index because
it sorts the streamed documents locally.

## CRUD explanation

- **Create:** the add button validates trimmed input and adds a document with a
  title and server creation timestamp.
- **Read:** `tasks.snapshots()` streams the collection into the task list;
  Firestore changes update the screen without a manual refresh.
- **Update:** the pencil button loads the selected title into the entry field;
  the check button updates that document.
- **Delete:** the trash button asks for confirmation before deleting the
  selected document.
- Empty task names are rejected, and read/write errors are shown in the UI.

## Code organization

- `lib/main.dart` initializes Firebase and contains the screen, input
  validation, task actions, and loading/error/empty states.
- `lib/todo_repository.dart` defines the task model and repository contract,
  with the Firestore collection implementation.
- `test/widget_test.dart` checks validation and the create/edit/delete UI flow
  with an in-memory repository.

## Screenshots

The image below is the supplied target UI reference. Capture a fresh screenshot
from the configured app on an emulator or device for final submission.

![Supplied To-Do List UI reference](screenshots/todo-list-reference.png)

## Run and test

```shell
flutter pub get
flutter run
flutter test
```
