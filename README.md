# Meltemi Astrophotography

<a href="https://apps.apple.com/app/id6849789684"><img src="https://tools.applemarketingtools.com/api/badges/download-on-the-app-store/black/en-us" alt="Download on the App Store" height="40"></a>

Website: [meltemiapps.co.uk/meltemi-astrophotography](https://meltemiapps.co.uk/meltemi-astrophotography/)

Astrophotography planner for iPhone, iPad and Apple Watch, by Meltemi Apps Ltd. For beginners and professionals.

- **Tonight:** darkness, Moon and Milky Way core for any place, on a chart of the whole night. Map with live coordinates, dark-sky places, your own pin, and an estimated Bortle class
- **Gear Guide:** cameras, lenses, telescopes, mounts and companion kit by skill level, with specifications
- **Alarms:** reminders that take their time from the sky, also every night, with sounds and a watch haptic
- **Field Guide:** NPF and 500 rule calculator, dew point, advice on places and conditions, packing list
- **Theory:** exposure, calibration frames, image scale, polar alignment and guiding, stacking
- **Everywhere:** Home Screen and Lock Screen widgets, Live Activity, watch app and complications, red light mode

No accounts, no tracking, no data collection. See [PRIVACY.md](PRIVACY.md).

## Build

Needs Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen). Runs on iOS 18 and watchOS 11 or later, with Liquid Glass from version 26.

```sh
xcodegen generate
scripts/build.sh           # all targets for the simulator
scripts/test.sh iphone     # unit and UI tests; also: ipad
```

To run on a device, put `DEVELOPMENT_TEAM = <your team>` in `Config/Local.xcconfig`. `scripts/make-assets.sh` makes the icons and sounds, `tools/content.py` the gear list and the theory texts, and `scripts/strings.sh` collects texts into the string catalogue.

Texts are in English. The catalogue is ready for `el`, `es`, `es-MX`, `it`, `ja` and `zh-Hant`. The app is not meant for distribution in mainland China, so there is no `zh-Hans`.

## Accuracy

Positions follow Jean Meeus, *Astronomical Algorithms*. Unit tests check them against the book's worked examples. The Bortle class is an estimate from the distance to about 200 cities.

## Licence

GPL-3.0-or-later, with an additional permission for app stores. See [LICENSE](LICENSE) and [COPYING.APPSTORE.md](COPYING.APPSTORE.md).
