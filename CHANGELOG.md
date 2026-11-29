# Changelog

## 0.1.1 - Unreleased

- A session ends when its voice token expires. Before, a client that stayed connected could keep
  listening past the token's lifetime.
- After a map change, a player's position from the old map is no longer used in the new one.

Protocol, token format and token library are unchanged; only the relay needs to restart.

### Compatibility

| | |
|---|---|
| Wire protocol | 2 |
| Token format | `DVT2` |
| Voice shim | 0.3.0 or newer |
| Game `gmesdk.dll` | 2.5.11.0fa37e19 |

### Testing

Automated tests pass. Not yet tested in the game.

## 0.1.0 - 2026-11-29

First release.

- Forwards proximity voice between players running the
  [gme-voice-shim](https://github.com/DuneDocker-app/gme-voice-shim), in the same map and within
  range.
- Signed voice tokens that expire (24 hours by default), issued by the Director through
  `libAuthbuffer.so`, with hints for the client: relay host and port, range, bitrate, voice on or
  off, and the oldest client allowed.
- Encrypted sessions (X25519 and AES-128-GCM), an identity clients pin on first contact, and limits
  on failed logins, handshakes and packets.
- A summary in the log once a minute while anyone is connected.
- `-version`, and the version in the startup log line.

### Compatibility

| | |
|---|---|
| Wire protocol | 2 |
| Token format | `DVT2` (the Director's stock tokens are refused) |
| Voice shim | 0.3.0 or newer |
| Game `gmesdk.dll` | 2.5.11.0fa37e19 |

### Testing

Automated tests pass. Two players hearing each other in the game was tested before signed tokens,
not yet on this version.
