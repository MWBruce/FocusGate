# FocusGate

FocusGate is an iOS focus-scheduling app built on my own library of reusable components called AppModulesLib. It depends on
the AppModulesLib source revision for 1.0.0
([commit](https://github.com/MWBruce/AppModulesLib/commit/7a105f68b724f7d60c19c224bd87484d37d5b940))
through Swift Package Manager. The 1.0.0 tag is present locally but is not
published to GitHub, so the dependency is pinned directly to that commit.

The app includes persisted schedules and preferences, Screen Time selection
and enforcement, a daily usage report, optional location triggers and
notifications, and a persisted onboarding flow. FocusGate-specific screens and
the Device Activity extensions live in this repository; reusable UI and
services come from AppModulesLib. A bounded set of app-open, schedule, and
manual-session events is kept on-device only; it is never uploaded and is
removed when local data is cleared.

## Build and install

Boot an iPhone or iPad simulator, then run:

```sh
./install.sh
```

Run the launch smoke test on an available iPhone simulator with:

```sh
./test.sh
```

The Xcode project is generated from `project.yml` using XcodeGen.

## Simulator walkthrough

These screenshots show how FocusGate currently works in the iOS Simulator:

### Home

Home shows the current schedule and provides shortcuts to manage schedules or
create a session.

![FocusGate Home in the iOS Simulator](screenshots/Screenshot%202026-12-05%20at%206.22.03%E2%80%AFpm.png)

### Sessions

Sessions lists enabled and disabled schedules, their active status, and a
button to create a session. Select a schedule to edit it.

![FocusGate Sessions in the iOS Simulator](screenshots/Screenshot%202026-12-05%20at%206.21.56%E2%80%AFpm.png)

### Schedule editor

The editor configures a schedule's type, timing, apps and websites, and
optional notifications.

![FocusGate schedule editor in the iOS Simulator](screenshots/Screenshot%202026-12-05%20at%206.22.33%E2%80%AFpm.png)

### Screen Time report

The report screen lets you select a day and view daily device activity when
Screen Time data is available.

![FocusGate Screen Time report in the iOS Simulator](screenshots/Screenshot%202026-12-05%20at%206.22.10%E2%80%AFpm.png)

### Settings

Settings shows permission status and links to appearance and other preferences.

![FocusGate Settings in the iOS Simulator](screenshots/Screenshot%202026-12-05%20at%206.22.15%E2%80%AFpm.png)

## Device setup

The app's screens can be exercised in the iOS Simulator. To use Screen Time
authorization and enforcement on a physical device, FocusGate needs signing
from a paid Apple Developer Program team; Personal Teams don't support the
Family Controls development capability. Configure provisioning for the app and
Screen Time extensions, including the `group.com.maxwellbruce.focusgate` App
Group wherever it is declared in the target entitlements.

Before distributing FocusGate, request Apple's Family Controls distribution
entitlement for the app and its Screen Time extensions. See Apple's
[Family Controls entitlement guide](https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement).
