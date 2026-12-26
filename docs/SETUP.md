# Setup

You need a PSP with [ARK](https://github.com/PSP-Arkfive/ARK-5), an iPhone with
iOS 16 or later, a Mac with Xcode, and [PSPDEV](https://pspdev.github.io/) to build
the PSP part.

## 1. iPhone

1. Connect the iPhone by cable, unlock it and trust the Mac.
2. Turn on **Settings > Privacy & Security > Developer Mode**.
3. Install the helper with `brew install ideviceinstaller`.
4. Run `ios/install.sh TEAM_ID`. Your team ID is in Xcode's account settings. A free
   Apple ID works.
5. If iOS blocks the app, trust it in **Settings > General > VPN & Device
   Management**.
6. Open Pocket Fix, tap **Share location with PSP**, and allow location with
   **Precise** on.

The script avoids Xcode's Run button on purpose. Xcode 26.6 has no device support
files for the iPhone 18 Pro, so that button fails with "The developer disk image
could not be mounted".

## 2. Hotspot

1. On the iPhone, open **Settings > Personal Hotspot**. Turn on **Allow Others to
   Join** and **Maximize Compatibility**.
2. On the PSP, open **Settings > Network Settings > Infrastructure Mode**. Scan for
   the hotspot, choose **WPA-PSK (AES)** and enter its password.

The PSP's own connection test still fails with 80410D09 until step 4 is done.

## 3. GPSemu

1. Put `GPSemu.prx` from [its releases](https://github.com/RegularRabbit05/GPSemu/releases)
   in `ms0:/SEPLUGINS/`.
2. Add a line for each game to ARK's `PLUGINS.TXT`, which is in
   `ms0:/PSP/SAVEDATA/ARK_01234/` or `ms0:/SEPLUGINS/`:

```
UCES00881, ms0:/SEPLUGINS/GPSemu.prx, on
```

GPSemu's own package lists UCES00881 to UCES00886, UCES00853 and NPES00053.

For homebrew, use the full path of the app instead of a game ID:

```
ms0:/PSP/GAME/MyApp/EBOOT.PBP, ms0:/SEPLUGINS/GPSemu.prx, on
```

**If you move the app into a category folder, change this path too.** Otherwise
GPSemu silently stops loading.

## 4. WiFi Check

1. Run `make` in `psp/` and copy `EBOOT.PBP` to `ms0:/PSP/GAME/WiFiCheck/`.
2. Open WiFi Check. The first time, it asks you to slide the WLAN switch off and on.
3. Press **Square** to install the automatic hotspot fix. Your old plugin list is
   kept as `PLUGINS.BAK`.
4. With Pocket Fix open on the iPhone, choose the hotspot and press **X**.
5. When it says **Pocket Fix: WORKING**, press **X** again. GPSemu now uses that
   network.

Quit, and start your game.
