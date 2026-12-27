# Cupcake merged client

Merged from every file Ziad sent, in this order: v5 (engine) -> v6_UI -> v7 (look) -> v12 (profiles, friends) -> v13 (live voice rooms) -> v14 (stage and host controls).

## How the merge was done
The drops are linear, not parallel: v5's file set is a subset of v6's, v6's of v12's, v12's of v13's, and v14 has exactly v13's file list with six files changed. So the merged project is v14's tree, which already carries every file from v5, v6, v12 and v13. Nothing was lost by merging that way; I checked the file lists version by version.

Contributions:
- v5: the working engine - LiveKit voice, room seats, gifts, wallet, agency screen, the Node/Express reference server, the Prisma schema.
- v6_UI: UI polish on v5.
- v7: his own UI package - the dark look (bg #160526, panel #2B1046, pink #FF38C8, purple #9B45FF, gold #FFC857, GlowCard, 20px corners, five-tab nav). Its demo screens are not used; its design is, through lib/theme/v7_theme.dart.
- v12: friends_screen.dart and profile_screen.dart.
- v13: live voice room polish.
- v14: host controls - remove a speaker from the stage, conflict-safe seat claim and lock.

## Screens in this build
- Login: email + password against /api/auth/login, token saved, register path.
- Home / rooms: room list, create room, entry to the room screen.
- Room: 8 seats, claim/release, host lock/unlock, LiveKit connect and mic publish, gifts, and the host removing a speaker on long-press.
- Features: gifts, wallet ledger, VIP plans, withdrawal request, report a user.
- Agency: create or join an agency, members.
- Friends: list, incoming/outgoing requests, accept/decline, search, add, remove.
- Profile: display name, bio, avatar URL, save.

## Active theme
v7 dark is wired and active: main.dart uses cupcakeThemeV7(), and the five shared colour constants carry the v7 values. Screens that hard-coded dark-on-light text (black54/black87/grey) now use white equivalents so the text stays readable on the dark background. English throughout, per his decision.

## Realtime
Socket.IO is gone from the client: no import, no field, no emits, and socket_io_client is out of pubspec. A 5-second timer refreshes seats while in the room, and the LiveKit RoomDisconnectedEvent handler drops the mic and tells the user they are off the stage. That is how a host removal reaches the person now - the Worker cannot run Socket.IO (it is request-scoped).

## Endpoints the client calls that the Worker does not have yet
- POST /api/rooms/:id/stage/:userId/remove
- GET /api/friends, GET/POST /api/friends/requests, POST /api/friends/requests/:id/accept and /decline, DELETE /api/friends/:id
- GET /api/users/search?q=
- PATCH /api/me/profile {displayName, bio, avatarUrl}
All of these are written and waiting in the Worker bundle already sent for deploy, together with the displayName/bio columns and the FriendRequest table.

## Unverified
Nothing here has been compiled or looked at: there is no Flutter SDK on this box. The first GitHub Actions run is the real check. If it fails it will be on my edits - the socket removal and the theme wiring are the only files I touched beyond adding files.

## Note
mobile/lib/l10n/arabic_from_live.json is the Arabic harvest from the live bundle. It is kept for reference only; it is not used and nothing Arabic ships.
