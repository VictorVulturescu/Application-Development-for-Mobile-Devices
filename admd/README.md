# ADMD

Shared Flutter application for the Application Development for Mobile Devices labs.
The lab 2 users, accounts, and library exercises are retained.

## Lab 6, Task I: Firebase authentication (iOS)

Startup initializes Firebase with `lib/firebase_options.dart` and initializes
GoogleSignIn once before running the app. `lib/auth/auth_service.dart` wraps
email/password registration, login, Google credentials, and sign-out. The login
form has a sign-up toggle, validation, progress, and friendly errors. Failed
credentials share one message so sign-in does not disclose registered emails.

Task I's `AuthGate` listens to `authStateChanges()` and shows a loading screen until the
first event. Signed-out users see Login; signed-in users see the existing four
lab tabs with a Sign out action. The TodoBloc is created only inside the signed-in
branch and disposed on logout. No cached `currentUser` or manual navigation is
used. Task II now uses the router below; `AuthGate` remains as the Task I reference.

Firebase project: `admdlab6vv`; iOS bundle ID: `com.example.flutterLab2`.
In Firebase Authentication, enable Email/Password and Google (choose a support
email). After enabling Google, refresh the downloaded configuration and add the
iOS OAuth client and callback scheme:

```sh
flutterfire configure --project=admdlab6vv --platforms=ios
python3 tool/configure_google_ios.py
```

The Python helper reads the real CLIENT_ID and REVERSED_CLIENT_ID from
`ios/Runner/GoogleService-Info.plist`, preserves other URL schemes, and updates
`ios/Runner/Info.plist`. It refuses to write anything if the OAuth IDs are absent.
Fully stop and rebuild the app after this native configuration change.

Run on an iPhone Simulator with `flutter devices` followed by
`flutter run -d <simulator-id>`. macOS desktop is not configured for Firebase.
For presentation: register an email account, sign out, sign in with that account,
demonstrate a generic failed-login error, then Google sign-in and sign-out.
Confirm restart restores the Firebase session. The lab also requires Google
sign-in on a real device; a simulator run alone does not verify that criterion.

```sh
flutter test test/auth/auth_test.dart
```

These tests cover auth-stream transitions, credential privacy, input validation,
duplicate-submit prevention, Google cancellation, and clearing Firebase even if
Google sign-out fails. Live provider and device checks require Firebase setup.

## Lab 6, Task II: Protected routing

The active app uses `MaterialApp.router` with `/login`, `/` (the existing Home
tabs), and `/live`. Home's **Open live screen** icon pushes the Live destination;
its Back action returns Home. Task III now provides the live WebSocket screen.

`lib/routing/app_router.dart` defines the local `GoRouterRefreshStream` adapter
and router. The adapter listens to Firebase's `authStateChanges()`, tracks the
latest stream-derived sign-in status, and notifies `refreshListenable` on every
event. The redirect waits for the first auth event before resolving startup or a
cold deep link. Signed-out visits to private paths go to `/login`; signed-in
visits to `/login` go to `/`. Returning `null` allows valid routes without loops.
Home's sign-out button only calls the auth service; the stream triggers routing.
Sign-out on Live also replaces the private back stack. The router and its auth
subscription are disposed with the app.

The iOS Info.plist registers the `admd` URL scheme alongside Google's callback
scheme, and enables Flutter deep linking. Fully stop and rebuild after this
native change. Build and launch the app yourself, then verify:

1. Sign in with email/password, open Live, and return Home.
2. Sign out from Home: Login appears automatically.
3. While signed out, open the deep link from another terminal:

   ```sh
   xcrun simctl openurl booted 'admd://app/live'
   ```

   Login must remain visible; Live must not appear. Sign in from Login and confirm
   Home opens (the lab expects `/`, rather than resuming `/live`).
4. While signed in, open the same deep link: Live should appear. Its Back action
   returns Home even when launched directly.
5. Also test the deep link with the app terminated, both with and without a saved
   session, to check Firebase session restoration.

```sh
flutter test test/routing/app_router_test.dart
```

Router tests use fake auth events and no Firebase or network calls. They check
cold/warm deep links, restored sessions, login redirect loops, automatic sign-out,
private back-stack removal, and fail-closed behavior on auth-stream errors.

## Lab 6, Task III: WebSocket live screen

`lib/live/live_screen.dart` connects in initState and disposes its connection and
controllers when leaving the route. `LiveConnection` awaits `channel.ready`,
listens for echoes, and retains the most recent 100 messages in memory. Sending
writes to the socket sink; only a received echo adds a row. The newest message
appears at the bottom, and the list can scroll to older messages. History survives
reconnections on the same screen, but is cleared when leaving that screen.

The banner shows Connecting, Live, or Disconnected. Sending is disabled until the
handshake completes. A failed handshake or stream disconnect schedules a retry
after 2 seconds; Retry now allows an immediate attempt. Handshakes time out after
8 seconds. WebSocket pings every 5 seconds detect silent network loss, and
returning to the foreground starts a fresh connection. Cleanup cancels timers
and the stream subscription before closing the sink, and ignores late callbacks.

The local Go echo server in `tool/echo_server/` follows the lab's Gorilla WebSocket
example, adds error handling, and logs connections, received/echoed messages, and
disconnects. It echoes only to the sender; it does not broadcast to other clients.
If Go is missing, install it once with `brew install go`. In a separate terminal,
starting from `admd/`:

```sh
cd tool/echo_server
go mod tidy
go run .
```

Keep this terminal open while using Live. Stop with Ctrl+C. Port 8080 must be free.
The default endpoint is `ws://localhost:8080/echo` for iPhone Simulator and
`ws://10.0.2.2:8080/echo` for Android Emulator. iOS permits local networking through
Info.plist and has a local-network permission description for physical devices.
Fully rebuild after this native settings change.

On a physical iPhone, use your Mac's LAN IP (same Wi-Fi), allow local-network
access if prompted, and allow the server through the Mac firewall if needed:

```sh
flutter run -d <iphone-id> --dart-define=LIVE_WS_URL=ws://<mac-lan-ip>:8080/echo
```

Presentation checks, with the server running:

1. Sign in, open Live, wait for the Live banner, send a message, and observe its
   echo immediately without refresh. The server logs both receive and echo.
2. Leave Live and check the server logs a disconnect. Reopen to create a fresh
   connection; leaving during Connecting should also clean up safely.
3. Stop the server: the banner changes to Disconnected and retries. Restart it:
   the screen reconnects without navigation or refresh; send another message.
4. On a physical device, toggle airplane mode, then restore Wi-Fi. Allow the ping
   timeout, connection timeout, and retry delay to elapse; the banner should
   eventually return to Live. Simulator loopback is not a real airplane-mode test.

```sh
flutter test test/live/live_connection_test.dart
```

Automated tests cover readiness, bounded history, send behavior, failed
handshakes, reconnection, timeouts, canceled retries, and late events after
disposal. The app/device and Go server checks are separate manual validations.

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

The app loads `/todos` on startup through TodoBloc (Lab 5 Task II).
Tap **Load todos** to fetch the list again.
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


## Lab 5, Task I: Cubit

`lib/todos/cubit/todo_state.dart` holds immutable todos, loading, errors, and logs.
Equatable compares states by value. `TodoCubit` owns load, add, toggle, remove,
and Undo, and retains the Lab 4 API and retry demo. Closing the cubit cancels its
request and guards against late emissions.

Task I used `TodoCubit()..load()` above the app. Hot restart after this
provider change. `lib/todos/screens/todo_screen.dart` renders with BlocBuilder
and calls methods through `context.read<TodoCubit>()`. Its State keeps only input
and scroll controllers, with no setState or ValueNotifier. `Todo.copyWith`
creates a new model when toggling completion.

Presentation: show automatic loading, add a task, toggle it, swipe and Undo.
Then show the provider, Cubit methods, TodoState.props, and BlocBuilder.
Run `flutter test test/todos/todo_cubit_test.dart` to demonstrate state equality,
immutable updates, loading/failure handling, and safe close.


## Lab 5, Task II: Bloc and repository

The active app now provides `TodoBloc(TodoRepository())..add(LoadTodos())`.
The Cubit files remain as the Task I reference. The screen uses
`BlocBuilder<TodoBloc, TodoState>` and dispatches events with `.add(...)`.

- `lib/todos/bloc/todo_event.dart`: LoadTodos, AddTodo, ToggleTodo, RemoveTodo,
  plus UndoRemoveTodo and ForgetRemovedTodo for the existing snackbar behavior.
- `lib/todos/bloc/todo_bloc.dart`: one `on<Event>` handler per action. No Dio
  client or JSON parsing lives in the Bloc.
- `lib/todos/todo_repository.dart`: wraps Lab 4's TodoApi and owns cancellation.
  The existing HTTP/retry implementation stays in TodoApi behind this boundary.

Hot restart after switching providers. The interface looks the same; show the
checkbox callback dispatching `ToggleTodo(todo.id)`, its handler, and `emit`.
Then show LoadTodos calling the repository. Add, toggle, swipe, Undo, and the
failed-request retry demo still work. Changes are local until the next load.

## Lab 5, Task III: bloc_test

`test/todos/todo_bloc_test.dart` builds TodoBloc with a mocktail repository;
no real repository or HTTP client is constructed. `act` dispatches AddTodo('Milk')
then ToggleTodo(1). `expect` checks exactly two states in order: Milk unchecked,
then Milk checked. `verifyNever` confirms these local edits never fetch data.
bloc_test manages the Bloc's subscription and closes it after the test.

Run live for the presentation from the `admd` directory:

```sh
flutter test test/todos/todo_bloc_test.dart
```
