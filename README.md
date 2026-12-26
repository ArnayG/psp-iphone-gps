# PSP GPS from an iPhone

Gives a PSP your iPhone's GPS position over Personal Hotspot, for Go!Explore and
other software made for Sony's GPS receiver.

```
iPhone GPS -> PSP GPS (iPhone app) -> hotspot -> GPSemu (PSP plugin) -> game
```

[GPSemu](https://github.com/RegularRabbit05/GPSemu) already does the PSP side, and
has an [Android app](https://github.com/RegularRabbit05/GPSemu-Android). This
project adds what an iPhone needs:

| Part | What it does |
|---|---|
| [`ios/`](ios) | **PSP GPS**, an iPhone app that answers GPSemu and shows your position on a map |
| [`psp/`](psp) | **WiFi Check**, a PSP app that tests the whole chain and picks the network for GPSemu |
| [`psp/plugin/`](psp/plugin) | **Hotspot fix**, a plugin that lets a PSP-3000 join an iPhone hotspot |

![PSP GPS sending a position, in light and dark mode](docs/app.png)

- [Setup guide](docs/SETUP.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)
- [Protocol and findings](docs/HOW-IT-WORKS.md)

## Status

| | |
|---|---|
| Works on hardware | WiFi Check joined an iPhone 18 Pro hotspot and got full positions from the app's first version, in 39 and 44 ms |
| Works on hardware | The hotspot plugin started in GPSemu's setup app, which then reached the iPhone |
| Not yet confirmed | The current iPhone app with a real PSP. It passes its server tests on a Mac and installs on an iPhone 18 Pro |
| Not yet confirmed | A game receiving positions through GPSemu and an iPhone |
| Tested with | One PSP-3000, firmware 6.61, ARK-5 |

Download WiFi Check, with the plugin inside, from [Releases](../../releases). The
iPhone app has to be built and signed with your own Apple ID.

## Every time you play

1. If the PSP was fully shut down and your custom firmware is temporary, start it.
2. On the iPhone, open **Settings > Personal Hotspot** and stay on that screen
   until the PSP connects.
3. Open **PSP GPS**. It starts sharing by itself if it was on last time.
4. Start the game and turn on its GPS.

A free Apple ID signs PSP GPS for 7 days. Run `install.sh` again to renew it. The
app was called Pocket Fix at first. The new one replaces it, but close the old one from
the app switcher, because iOS waits for that.

## Privacy

PSP GPS sends your position only to devices on your own hotspot. Sharing with a
normal Wi-Fi network is off by default. The app's map comes from Apple, which receives
the area shown. Nothing else goes to the internet, and the logs contain no positions,
network names or passwords.

## Credits

[GPSemu](https://github.com/RegularRabbit05/GPSemu) by RegularRabbit05,
[ARK](https://github.com/PSP-Arkfive/ARK-5) and [PSPDEV](https://github.com/pspdev).
The hotspot fix has its own repository,
[psp-iphone-hotspot](https://github.com/ArnayG/psp-iphone-hotspot), with the full
investigation. No Sony code is included. Not affiliated with Sony or Apple.
