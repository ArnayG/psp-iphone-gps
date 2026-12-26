# Troubleshooting

Start with WiFi Check. It tests each link in order, so it shows which one failed.

| WiFi Check says | Meaning | What to do |
|---|---|---|
| failed, 80410D09 | The iPhone refused the PSP | Check that the hotspot fix is ON. Check for WPA-PSK (AES) |
| failed, 80410106 | Seen once, just before a try that worked. Exact meaning unknown | Open the Personal Hotspot screen on the iPhone and try again |
| CONNECTED, PSP GPS did not answer, error 111 | The PSP reached the iPhone, but no app was listening | Open PSP GPS and tap Share location |
| CONNECTED, incomplete | The app was open but had no position yet | Wait for PSP GPS to show a position. Try outdoors |
| PSP GPS: WORKING | Everything up to GPSemu works | Look at the game's plugin line |

## The hotspot works in WiFi Check, but not in games

Starting a game reloads Sony's original Wi-Fi firmware, so the fix is lost. Install
the automatic fix with **Square**. Its last result is in
`ms0:/SEPLUGINS/hotspot_fix.txt`.

## GPSemu's setup app says "Test failed" or never finishes

Three things caused this with an iPhone:

- **The hotspot fix was missing**, as above.
- **Early versions of the iPhone app, then called Pocket Fix, never answered it.** The
  setup app waits for a position without asking, and those versions replied only when
  asked. PSP GPS sends one
  as soon as the PSP connects, like the Android app.
- **The setup app waits only 5 seconds** to join. Joining an iPhone took about 4.2
  seconds here, so it can fail even when everything is right.

You can use WiFi Check instead. It writes the same setting.

## The game shows Rome

GPSemu reports a fixed position in central Rome (41.8933, 12.4829) until a phone
answers. Seeing Rome means the plugin loaded, but no real position has arrived.

## GPSemu uses the wrong network

It reads only the **first line** of `ms0:/SEPLUGINS/GPSEMU/wifi.txt`. That line must
be the PSP's name for the connection, which can differ from the hotspot's name.

## `install.sh` stays at "Installing"

The app is open on the iPhone, and iOS waits for it to close. Close it from the app
switcher.

## GPS stops when the iPhone locks

Sharing continues with the screen locked. If the hotspot goes to sleep, open the
Personal Hotspot screen again.

## Everything stopped after the PSP was off

If your custom firmware is temporary, plugins and homebrew don't work until you
start it again. Homebrew then shows as "Corrupted Data", but the files are fine.

## The PSP no longer starts a game properly

Hold **START** while the game launches. ARK then skips all plugins. You can remove
the hotspot fix in WiFi Check with **Square**.
