# ADMD

Shared Flutter application for the Application Development for Mobile Devices labs.
The lab 2 users, accounts, and library exercises are retained.

## Run

```sh
cd admd
flutter pub get
flutter run
```

## Check

```sh
flutter analyze
flutter test
```

The Dart package and project directory are named `admd`; the displayed app name is
`ADMD`. Platform application IDs are retained to preserve the existing app identity.

## Lab 4, Task I

`lib/models/todo.dart` defines the immutable API model with generated JSON
serialization and equality over `userId`, `id`, `title`, and `completed`.
The Lab 3 screen retains its notifier-based todo state for now; loading API
models into that screen belongs to Task II.

After changing the model, regenerate the checked-in serializer:

```sh
dart run build_runner build
dart run tool/todo_equality.dart
```

The equality demo prints `true` for two separate todos with matching fields.

## Lab 4, Task II

The Todo screen starts empty for the presentation. Tap **Load todos** to fetch
`/todos` using Dio and the generated Todo model. Hot restart the app to start
empty again; hot reload preserves the existing state.
Checkbox changes, additions, and swipe/Undo remain local and are reset by Load todos.
Loading and errors appear above the list; Load todos also retries after a failure.

For the presentation, tap **Demo failed request** to request `/nope`. The visible
log shows five attempts and four exponentially growing delays with random jitter
(400–799, 800–1599, 1600–3199, 3200–6399 ms). The final failure keeps existing
rows intact. Tap **Load todos** to return to the successful endpoint.

Normal requests retry connection failures, timeouts, HTTP 408/429, and server
errors. Retrying HTTP 404 is deliberately limited to the lab demonstration.
Android internet permission and macOS outgoing network entitlements are enabled.

You can also verify the real endpoint from the terminal:

```sh
dart run tool/fetch_todos.dart
```
