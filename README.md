# Market

Browse DummyJSON products on Android, iOS or web. Scroll for more, pull down
to refresh, or open a card for details. The moon/sun control switches themes.
The checklist opens the existing offline task manager with its saved tasks.

## Setup

Use current stable Flutter with Dart 3.9 or later. Run `flutter doctor`.
For Android install Android Studio and the Android SDK, accept the licenses
and start an emulator or connect a device. For iOS use macOS, Xcode and
CocoaPods with a simulator or a signed device. Chrome is sufficient for web.

```sh
git clone --branch feture1 https://github.com/ankitmobiosolutions-create/demoapp.git
cd demoapp
flutter pub get
flutter run
```

Choose a device when prompted or use `flutter run -d chrome`. No API key
or platform regeneration is required. Products need internet access.
Images use CachedNetworkImage with disk caching on mobile. Web caching
depends on the browser.

## Architecture

- `lib/core` contains routing, themes, layout constants and the Dio client.
- `lib/features/products` separates the API and JSON mapping from the
  domain repository contract, use case and Riverpod presentation layer.
- `lib/tasks.dart` retains local task persistence via shared_preferences.

The initial GET to https://dummyjson.com/products uses limit=10 and skip=0.
Only successful pages advance skip. Results merge by ID until the server
total is reached or a page is empty. A failed request keeps visible products
and can be retried. Debug builds log requests through a Dio interceptor.

## Validation

```sh
flutter analyze
flutter test
```

Tests use controlled responses. On a device, scroll across several pages,
open a product, return and refresh. Disable connectivity to check retry,
then reconnect. Check both themes, rotate the device and reopen My Tasks
to confirm saved tasks persist.
