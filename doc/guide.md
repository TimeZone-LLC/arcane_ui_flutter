## Getting started

Use the Flutter adapter in the native app. Keep the screens, routing rules and application state in a Dart package that both your Flutter and Jaspr hosts can import. This lets a phone and a desktop share the same draft editor while each uses its own file picker.

For a new project, install Flutter and run the following commands. Version 0.8.0 was tested with Flutter 3.47.9 and Dart 3.13.7. The generator creates the shared app and both hosts. It also supplies native runner files for features such as image selection and deep links.

```sh
dart pub global activate arcane_ui_cli 0.8.0
arcane create field_notes
cd field_notes/native
flutter devices
flutter run
```

If several devices are available, use `flutter run -d DEVICE_ID` with an ID from the list. Test camera and protected storage features on a physical device with the app’s actual signing configuration.

For an existing Flutter app, add the two direct dependencies below to your Flutter project. Keep your existing Flutter SDK dependency and other application settings.

```sh
flutter pub add arcane_ui:0.8.0 arcane_ui_flutter:0.8.0
```

## Mount a shared screen

This minimal `lib/main.dart` displays a title and an empty state. The `ui` prefix makes it clear which widgets belong to the shared screen. Only the native host imports Flutter.

```dart
import 'package:arcane_ui/arcane_ui.dart' as ui;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/widgets.dart' as flutter;

void main() {
  flutter.WidgetsFlutterBinding.ensureInitialized();
  flutter.runApp(
    const ArcaneApp(
      restorationScopeId: 'field_notes',
      child: ui.Theme(
        data: ui.ArcaneTheme.shadcn,
        child: ui.Screen(
          title: 'Field notes',
          child: ui.Center(child: ui.Text('No notes yet')),
        ),
      ),
    ),
  );
}
```

`ArcaneApp` creates the Flutter application shell, navigator, route history and restoration scope. Pass the shared widget directly to `child`. Wrapping the root in another `MaterialApp` introduces a second navigator and can change which overlay handles Back.

Move the `ui.Theme` subtree into the shared package when you add the web host. Keep initialization, plugin registration and operating system configuration in the native app.

## Show pages with their own look

`ArcaneApp` also shows a `StyledPage` with its `StyledBox` widgets. The adapter lays out boxes and text by the rules of the browser and doesn't use Flutter's `Column` or `Text`. Letters differ slightly, since Flutter draws the fonts. Bundle every font that the styles name, or Flutter falls back to another one.

`package:arcane_ui_flutter/testing.dart` has `styledBoxesIn`, which returns the place of every box on the page. Compare it with the boxes that a browser reports to find where the two renderers disagree.

These parts differ from the browser:

- `StyledImage` can't read SVG files. Use `StyledDrawing`.
- `newTab` on a link has no effect, and `BoxDevice.reducedTransparency` never applies.
- The scrollbar of a box inside the page can't be dragged. Escape doesn't empty a search field.
- Scrollbars lie over the page and take no room, so `keepsRoom` has no effect.
- `StyledSelect` opens a list of the adapter and not the one of the operating system.
- Screen readers don't hear of the `keys` of a `BoxSemantics`.
- Boxes are laid out from left to right only.
- An absolutely placed child of a grid ignores its `column` and `row`.
- A grid item over several rows with an `aspectRatio` needs a width or a height.
- Table columns can come out wider or narrower when only spanning cells cover them, or when a cell without a width holds a box with an `aspectRatio`.
- Text that fits to a fraction of a pixel can wrap at another word.
- `LineSeat.middle` and `LineSeat.bottom` can be off in nested boxes with different text sizes.
- List items in newspaper columns have no marker. A `details` box that is a flex box or a grid doesn't fold.
- Underlines cross the tails of letters, and dashes on round corners can start elsewhere.

## Add a Flutter control

A slot lets the shared screen request a small piece of native UI. Define one typed slot in shared code and import that declaration in each host. A fallback keeps the screen usable in tests or on hosts that omit the registration.

```dart
import 'package:arcane_ui/arcane_ui.dart' as ui;

const statusSlot = ui.Slot<String>('notes.status');

const savedStatus = ui.PlatformSlot(
  statusSlot,
  'Saved locally',
  fallback: ui.Text('Saved locally'),
);
```

In the Flutter host, import the shared declarations and use `nativeSlots()` to register a builder. The example assumes the shared package is named `arcane_app` and the previous code lives in `lib/status.dart`.

```dart
import 'package:arcane_app/status.dart';
import 'package:arcane_ui/arcane_ui.dart' as ui;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as flutter;

ArcaneApp buildApp() {
  final slots = nativeSlots()
    ..register(statusSlot, (text) {
      return flutter.Chip(label: flutter.Text(text));
    });
  return ArcaneApp(
    slots: slots,
    child: const ui.Screen(title: 'Field notes', child: savedStatus),
  );
}
```

Call `flutter.runApp(buildApp())` in your entry point. Use `registerLayout` when the native container needs to render shared children. Its second argument is a render function that keeps the current theme, services and route history available to those children.

## Route incoming links

By default, `localRoute` accepts absolute paths such as `/notes/42`. It declines URIs with a scheme or authority. If your app registers a custom scheme, supply a decoder that maps only supported destinations to local paths.

```dart
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';

Uri? decodeNote(Uri link) {
  if (!link.hasScheme) return localRoute(link);
  if (link.scheme != 'fieldnotes' || link.authority != 'app') {
    return null;
  }
  final parts = link.pathSegments;
  if (parts.length != 2 || parts.first != 'notes') return null;
  final id = int.tryParse(parts.last);
  return id == null || id <= 0 ? null : Uri(path: '/notes/$id');
}
```

Pass `decodeLink: decodeNote` to `ArcaneApp`. Register the matching scheme in your platform project. The example translates `fieldnotes://app/notes/42` into `/notes/42` and drops query parameters and fragments. Your shared router still decides whether the active user can open that record.

Test the same link with the app closed and with a draft open. Press Back while a dialog is visible and check that it dismisses the dialog before leaving the page.

## Restore navigation and drafts

A stable `restorationScopeId` enables route and snapshot restoration. The adapter saves the route stack automatically. Save transient application values through the services attached to the shared screen’s `BuildContext`.

```dart
import 'package:arcane_ui/arcane_ui.dart' as ui;

Future<ui.Result<void>> rememberTab(ui.BuildContext context, String tab) {
  return context.services.call(
    ui.Operation.writeSnapshot,
    (key: 'notes.activeTab', value: tab),
  );
}

Future<String> restoredTab(ui.BuildContext context) async {
  final result = await context.services.call(
    ui.Operation.restoreSnapshot,
    'notes.activeTab',
  );
  return result.value == 'archive' ? 'archive' : 'inbox';
}
```

Use the scoped services supplied through the context. Calling `nativeServices()` again inside a shared widget creates a separate registry without the restoration handlers.

The encoded snapshot map has a 64 KiB limit. An oversized write returns `ServiceStatus.failure`. The route stack has a separate 64 KiB limit. Store small values such as an active tab or record ID here. Save the actual document before leaving the editor, since the operating system can discard restoration data.

## Choose storage by lifetime

| Need | Operations | Host behavior |
| --- | --- | --- |
| Last sort order | `read`, `write` | Shared preferences with string keys and values |
| Sensitive credential | `secureRead`, `secureWrite`, `secureDelete` | Platform protected storage |
| Saved attachment | `store`, `load` | Files inside the app’s private `arcane-files` directory |
| Temporary view state | `writeSnapshot`, `restoreSnapshot` | Flutter restoration bucket when enabled |

Use a simple filename such as `note-42.jpg` with `Operation.load`. The adapter rejects paths and searches only its own attachment directory. On this host, `store` delegates to `save`. Use a separate export or sharing flow for user-visible destinations.

A successful secure read with a null value means the key is absent. An unavailable result can mean a locked keyring or a missing entitlement. Check the status before deciding whether to ask the user to sign in again.

## Configure photos and permissions

The default `nativeServices()` registry exposes camera capture on Android and iOS. Check `context.services.supports(ui.Operation.camera)` before showing the control. Registration alone cannot guarantee that the device has a camera or that the user will grant access.

1. On iOS, set meaningful `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` strings in `Runner/Info.plist`. The generated runner provides a camera availability channel. A custom host can pass an asynchronous `cameraAvailable` callback to `nativeServices`.
2. On Android, check `Operation.recoverImage` after a restart. The OS can recreate the activity during selection. A successful recovery with a null value means there is no pending image.
3. Keep the previous attachment until you have read the new file, validated its bytes with `Operation.validateImage`, and saved it successfully. Treat cancellation as a normal return to the editor.

For Apple builds, verify Keychain access using the real signing team. The generated macOS runner includes separate Keychain entitlements for signed builds. Leave ad hoc builds on their default entitlements. On Android, preserve the secure storage backup exclusions if you customize the generated runner.

## Test the native host

Run these commands from the generated project’s `native` directory. Widget tests cover the app’s behavior in Flutter. The device test exercises the running application on a selected target.

```sh
flutter pub get
flutter analyze
flutter test
flutter devices
flutter test integration_test/showcase_test.dart -d DEVICE_ID
```

For isolated widget tests, pass a fresh `ui.PlatformServices()` to `ArcaneApp` and register only the operations the test needs. Start with an unavailable camera, a cancelled picker and a failed save. Confirm that the draft and its original attachment survive each case.

When preparing a release, also test a narrow window, large text, keyboard navigation, a screen reader and a cold launch from a link. Repeat the secure storage flow in a signed build. A simulated successful service response cannot verify system permissions or entitlements.
