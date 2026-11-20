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
