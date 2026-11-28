<div align="center">

# Dune Voice Relay

**Proximity voice chat for self-hosted Dune: Awakening servers**

A tool in the [DuneDocker.app](https://dunedocker.app/) family.

![Go](https://img.shields.io/badge/Go-1.26-00ADD8) ![Docker](https://img.shields.io/badge/Docker-Ready-brightgreen) ![Transport](https://img.shields.io/badge/Transport-UDP%2019790-blue) ![Encryption](https://img.shields.io/badge/Encryption-X25519%20%2B%20AES--GCM-blue) ![Self--Hosted](https://img.shields.io/badge/Self--Hosted-Yes-brightgreen) ![Status](https://img.shields.io/badge/Status-Experimental-orange) [![License](https://img.shields.io/badge/License-MIT-brightgreen)](LICENSE) [![DuneDocker.app](https://img.shields.io/badge/Website-DuneDocker.app-f47fff)](https://dunedocker.app/)

</div>

The game's voice chat runs on Tencent GME, and its AppID is fixed in the client, so self-hosted
servers can't use it. This relay takes its place: players running the
[gme-voice-shim](https://github.com/DuneDocker-app/gme-voice-shim) client file send their
microphone to the relay, which forwards it to nearby players in the same map. The game plays it
from the speaker's character, talking indicators included.

Players without the client file play normally; they just don't hear or send voice.

## Quick start

The relay is built and run by [Dune Docker](https://dunedocker.app/):

```bash
dune voice-relay enable     # UDP 19790, 100 m range
dune restart director       # issues voice tokens (restarts Survival_1 too)
```

Then forward **UDP 19790** on your router to the host.

| Command | What it does |
|---|---|
| `dune voice-relay enable [--port N] [--max-range CM]` | Build and start the relay (range 1000-50000 cm) |
| `dune voice-relay status` | Health, identity fingerprint, and whether tokens are issued |
| `dune voice-relay disable` | Stop and remove the relay; restart the Director to stop tokens |
| `dune voice-relay rotate-key` | New AppKey; old tokens stop working until the Director restarts |

The same controls are in the Dune Docker console under **Settings → Voice Relay**:

<p align="center">
  <img src="docs/console-settings.png" alt="Voice Relay section in the Dune Docker console settings" width="720">
</p>

## Client setup

In the client's `gmeshim.ini`:

| Setting | Meaning |
|---|---|
| `relay=auto` | Use the game server's address on port 19790 (nothing to hand out) |
| `relay=auto:PORT` | Same address, another port |
| `relay=HOST:PORT` | Explicit address |
| `relay_pin=FINGERPRINT` | Lock the client to this relay from the first connection |

The client remembers the relay's identity on first connect and refuses a different one later,
so keep the identity file when you move or rebuild the server.

> [!NOTE]
> **Playing on several servers:** keep `relay=auto` and leave `relay_pin` unset. The client then
> follows whichever server you join and remembers each relay separately. `relay_pin` is a single
> value for every server, so any other server's relay is refused; and `relay=HOST:PORT` always
> uses that one relay, which rejects you on other servers.

> [!WARNING]
> The client file modifies the game. Use it only with BattlEye off (`-nobattleye`) on
> self-hosted servers. A modified client on an official server risks a ban.

## Building

```bash
go test ./...                        # Go 1.26
docker build -t dune-voice-relay .   # runs the tests, then builds
```

### Configuration

| Variable | Default | Meaning |
|---|---|---|
| `VOICE_RELAY_LISTEN` | `:19790` | UDP listen address |
| `VOICE_RELAY_APPKEY_FILE` | `/run/secrets/gme-appkey` | GME AppKey, shared with the Director |
| `VOICE_RELAY_IDENTITY_FILE` | `/run/secrets/voice-relay-identity` | Relay's long-term identity key |
| `VOICE_RELAY_APPID` | | GME AppID in the Director's tokens |
| `VOICE_RELAY_ROOM_PREFIX` | | Only accept this battlegroup's rooms |
| `VOICE_RELAY_MAX_RANGE` | `10000` | Range cap in cm (1000-50000) |
| `VOICE_RELAY_LOG_PINGS` | | `1` logs PING sources, for checking a port forward |

Flags: `-healthcheck` exits 0 if the local relay answers; `-fingerprint` prints the identity
fingerprint. The wire protocol is documented in [`protocol.go`](protocol.go).

## Security

- **Login:** every client presents the voice token the Director issued. The relay decrypts it
  with the AppKey and checks the voice ID, room, battlegroup and every fixed field.
- **Encryption:** the token is only sent after an X25519 key exchange; all traffic after that
  is AES-128-GCM with per-direction keys and a replay window.
- **Abuse limits:** 5 failed logins a minute locks an address out for a minute. A connected
  voice ID can only be taken over from the same IP or after 3 s of silence. Sessions start only
  after a return-address cookie, and replies to unproven addresses are never larger than the
  request, so the relay can't be used to flood anyone.
- **Scope:** clients only receive players in the same map instance and within range.

### Known limits

- **Positions come from the client.** A modified client can claim any spot in its map and hear
  players there.
- **Tokens aren't signed.** Funcom's format can be edited without the key; a careful edit can
  impersonate another player on the same battlegroup. Tokens never expire on their own, so
  `rotate-key` is the way to revoke them. Signed tokens are planned.

## Credits

- **Red-Blink**, maintainer of Dune Docker, for the original GME voice research that started
  this work.
- **Kenny**, for in-game testing as the second player, including the first session where two
  players heard each other through the relay.
