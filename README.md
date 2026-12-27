# Cupcake — v13 Live Voice Rooms

This milestone builds on v12 and focuses on real-time voice rooms using LiveKit. It retains profile editing, friend requests, discovery, wallet/gifts and the existing room/seat APIs.

## v13 changes

- LiveKit room connection from the Android Flutter client using short-lived server-issued JWT access tokens.
- Server-side publish permission: the room owner or a user holding a stage seat may publish microphone audio; listeners may subscribe but cannot publish.
- Eight stage seats remain managed through the authenticated seat endpoints. Claiming/releasing a seat refreshes the LiveKit token so publish permissions follow stage membership.
- Adaptive stream and dynacast options enabled for more efficient participant media delivery.
- Participant/speaking indicators, reconnect status, gift events and room-closed handling in the room screen.
- Android internet, microphone and audio-routing permissions are declared.

## Configure LiveKit

Create a LiveKit project (or run a self-hosted LiveKit server) and set these values in `server/.env`:

```env
LIVEKIT_URL=wss://YOUR_PROJECT.livekit.cloud
LIVEKIT_API_KEY=your_api_key
LIVEKIT_API_SECRET=your_api_secret
```

Keep the API secret on the server only. Never put it in Flutter, commit it to source control, or expose it to clients. The API returns a short-lived signed participant token after authenticating the user.

## Run backend

```bash
cd server
cp .env.example .env
# Set DATABASE_URL, a long random JWT_SECRET, and LiveKit values.
npm install
npx prisma migrate dev
npx prisma generate
npm run build
npm run dev
```

## Run Android app

```bash
cd mobile
flutter pub get
flutter run
```

Android emulator API endpoint is `http://10.0.2.2:4000` in `mobile/lib/config.dart`. For a physical phone, use the development computer's LAN IP. LiveKit must be reachable from the device over secure WebSocket (WSS) and the required media network paths.

## Voice API

- `POST /api/rooms/:id/token` — authenticated, short-lived LiveKit token. `canPublish` is true only for the room owner or a user who has claimed a stage seat.
- `GET /api/rooms/:id/seats` — stage roster.
- `POST /api/rooms/:id/seats/:seatNo/claim` — claim an available seat.
- `DELETE /api/rooms/:id/seats/mine` — release the caller's seat.
- `PATCH /api/rooms/:id/seats/:seatNo/lock` — host locks/unlocks a seat.

## Important production notes

- LiveKit credentials and PostgreSQL credentials must be configured outside source control.
- The Flutter and TypeScript builds have not been run in this environment; run the commands above and resolve any SDK-version-specific issues before release.
- Verify microphone permission prompts and real-device audio on multiple Android versions. Test speaker/Bluetooth routing, backgrounding, reconnects, network changes, and simultaneous participants.
- The current socket room join is used for lightweight UI events; LiveKit is the audio transport. For production, add rate limiting, room membership authorization, abuse controls, and observability.
- This is v13 development source, not a signed release APK or production-certified service.


## Version 1.4.0 — Stage & host controls

- Eight stage seats are initialized per room and broadcast seat changes to connected room members through Socket.IO.
- Seat claims use a serializable transaction and conditional update to reduce double-booking under concurrent requests. Clients should refresh after HTTP 409 conflicts.
- Members can release their own seat; hosts can lock/unlock empty seats. An occupied seat must be cleared before it can be locked.
- Hosts can remove a speaker from the LiveKit room; the server then releases that speaker's seat and broadcasts the moderation event.
- The mobile room screen refreshes seats on live events and reflects host moderation.

Host moderation requires valid `LIVEKIT_URL`, `LIVEKIT_API_KEY`, and `LIVEKIT_API_SECRET` values on the server. Never ship the API secret in the Android app. The Flutter client and server still need to be built and tested in their respective SDK environments before production use.
