# Feature Map

> A map of features from the user's point of view, so AI coding agents and developers share the same vocabulary during *runtime verification*.
> For each feature fill in: **where** (route/screen), **how to try it** (steps), **expected result**, and a **marker** (`data-testid` / `Key` / selector) so the agent never has to guess.

## Running the App

- Command: `flutter run`
- Device: any connected emulator/device, or `flutter run -d chrome` / `-d windows`
- Test account: none (the app has no login yet)

## Home Screen

| Feature | Location | How to try | Expected result | Marker |
|---|---|---|---|---|
| Home screen <!-- DRAFT: check --> | `lib/main.dart` (`MainApp`) | Launch the app | A screen with the centered text "Hello World!" | `find.text('Hello World!')` |

## Critical Flows (must be checked when touched)

1. **App launches without errors and shows the home screen.** <!-- DRAFT: check -->
2. _Add other flows that must never break._

## Error Signals to Check

- `flutter run` console: no red exceptions or stack traces.
- No overflow (yellow/black striped) banners on screen.
