# How it works

## Protocol

GPSemu replaces the PSP's USB GPS driver. It joins the network, connects to that
network's **gateway** on TCP port **52380**, and sends a newline about every 200 ms.
Each reply is one 244-byte packet. On a hotspot the gateway is the phone.

All values are little-endian with no padding.

| Offset | Type | Value |
|---|---|---|
| 0 | 6 × int16 | Year, month, day, hour, minute, second (Pocket Fix sends UTC) |
| 12 | 4 bytes | Fraction of a second. Pocket Fix sends 0 |
| 16 | float | Horizontal dilution (lower is better) |
| 20 | 4 bytes | Quality, fix mode, 2 reserved. Pocket Fix sends 1, 2, 0, 0 |
| 24 | float | Latitude |
| 28 | float | Longitude |
| 32 | float | Altitude, metres |
| 36 | float | Reserved |
| 40 | float | Speed, km/h |
| 44 | float | Course, degrees from north |
| 48 | int16 | Satellite count |
| 50 | int16 | Reserved |
| 52 | 24 × 8 bytes | Satellites: number, elevation, azimuth (int16), signal, in use, 2 reserved |

Two behaviours matter to a server:

- **Send one packet on connect.** GPSemu's setup app never sends a newline.
- **Stay silent without a real fix.** GPSemu then keeps its last position.

## What iOS can't provide

- **Satellites.** Pocket Fix sends four placeholders, because PSP software may
  expect a satellite count.
- **Dilution.** It is estimated from the accuracy in metres.

## Why the iPhone hotspot failed

The hotspot requires 802.11g speeds (6, 12 and 24 Mbps). A PSP-3000 offers only
802.11b, so the iPhone rejected it with status 18. The PSP then showed 80410D09 and
blamed the security settings. The PSP's Wi-Fi chip has the missing speeds, but Sony
left them off. The fix changes one instruction in RAM. See the
[full investigation](https://github.com/ArnayG/psp-iphone-hotspot/blob/main/docs/INVESTIGATION.md).

## What didn't help

| Tried | Result |
|---|---|
| TKIP, then AES | Same error with both. AES is the right choice |
| Entering the password again | The failure comes before the password is used |
| Maximize Compatibility alone | Needed for 2.4 GHz, but not enough |
| Lower CPU speed | No change |

## Checks

- `ios/test.sh` runs the real server code on a Mac and talks to it as GPSemu does.
- The plugin's compiled code was run in a MIPS emulator against Sony's 6.61 Wi-Fi
  driver and chip firmware. Nine cases passed, including unknown firmware and the
  WLAN switch moving during the restart. Those files are Sony's, so that test isn't
  included. It can't show how a real chip behaves.
