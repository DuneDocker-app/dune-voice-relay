# dune-voice-relay

Proximity voice chat for self-hosted Dune: Awakening servers.

The game's proximity voice runs on Tencent GME, and the client's GME AppID is fixed in
`Audio.pak`, so a self-hosted server can't use Tencent's voice service. This relay replaces it.
Players who install the [gme-voice-shim](https://github.com/DuneDocker-app/gme-voice-shim)
client file (a replacement `gmesdk.dll`) send their microphone audio to the relay. The relay
forwards it to players in the same map within voice range, and the game plays it from the
speaking player's character, with the in-game talking indicators.

Players without the client file are unaffected: they hear nothing and send nothing.

## Running it

The supported way is through Dune Docker, which builds this image, stores the secrets and makes
the Director issue voice tokens:

```bash
dune voice-relay enable                     # UDP 19790, 100 m voice range
dune voice-relay enable --port N            # another port
dune voice-relay enable --max-range 15000   # voice range cap in cm (1000-50000)
dune restart director                       # restarts Survival_1 too
```

- `dune voice-relay status`: whether it is enabled, the container's health, the relay's identity
  fingerprint, and whether the Director issues tokens.
- `dune voice-relay disable`: stops and removes the container and image. Restart the Director
  to stop issuing tokens.
- `dune voice-relay rotate-key`: replaces the GME AppKey and restarts the relay. Every token
  issued so far stops working; restart the Director so players get new ones.

Forward the UDP port on your router to the host, the same way as the game ports.

### Building and testing on its own

```bash
docker build -t dune-voice-relay .   # runs go test ./... before building
go test ./...                        # Go 1.26
```

The binary is configured through environment variables:

| Variable | Default | Meaning |
|---|---|---|
| `VOICE_RELAY_LISTEN` | `:19790` | UDP listen address |
| `VOICE_RELAY_APPKEY_FILE` | `/run/secrets/gme-appkey` | GME AppKey (16 letters and digits), the same one the Director uses |
| `VOICE_RELAY_IDENTITY_FILE` | `/run/secrets/voice-relay-identity` | The relay's long-term identity key |
| `VOICE_RELAY_APPID` | | GME AppID the Director writes into tokens |
| `VOICE_RELAY_ROOM_PREFIX` | | Only accept rooms belonging to this battlegroup |
| `VOICE_RELAY_MAX_RANGE` | `10000` | Voice range cap in cm (1000-50000) |
| `VOICE_RELAY_LOG_PINGS` | | `1` logs every PING's source address, for checking a port forward |

Flags: `-healthcheck` pings the local relay and exits 0 if it answers; `-fingerprint` prints the
identity's fingerprint.

## How clients find it

With `relay=auto` in the client's `gmeshim.ini`, the client uses the address of the server the
game is logged into and port 19790, so nothing per-server needs handing out. `auto:<port>`
changes the port; `relay=host:port` sets both.

The client remembers the relay's identity the first time it connects to an address and refuses
a different one later. To protect the first connection too, give players the fingerprint from
`dune voice-relay status` and have them set `relay_pin=<fingerprint>` in `gmeshim.ini`. Keep the
identity file when you move or rebuild the server.

## Security

- Each client must present the voice token the Director issues at login. The relay decrypts it
  with the GME AppKey and checks that the voice ID and room match what the client claims, that
  the room belongs to this battlegroup, and that every fixed field is what the Director writes.
- An address that fails to log in 5 times within a minute is refused new handshakes for a minute.
- A connected voice ID can only be taken over from the same IP, or after its session has been
  silent for 3 seconds.
- A client only starts a session after proving it receives at its address (a returned cookie).
  No reply to an unproven address is larger than the packet that caused it, so the relay can't
  be used to flood someone else.
- The token is only sent after an X25519 key exchange. All later traffic is AES-128-GCM with
  per-direction keys, sequence numbers and a replay window.
- Clients only receive audio from players in the same room (map instance) within range.

### Known limits

- **Positions come from the client.** A modified client can claim to stand anywhere in its room
  and hear the players near that spot.
- **Funcom's token format has no signature.** A player holding a token can edit it without the
  key; a careful edit to part of the voice ID or room can get through, letting that player speak
  as someone else on the same battlegroup. Tokens never expire on their own; `rotate-key`
  invalidates them. Signed tokens are planned.

The wire protocol is documented in [`protocol.go`](protocol.go).

## The client file

The gme-voice-shim file modifies the game client. Only use it with BattlEye off (`-nobattleye`)
on self-hosted servers: a modified client file on an official server risks a ban.

## Credits

- **Red-Blink** (maintainer of Dune Docker): the original GME voice hand-off, which established
  that the client's AppID is fixed in `Audio.pak` and started this work.
- **Kenny**: in-game testing as the second player, including the first two-player session where
  both players heard each other through the relay.
