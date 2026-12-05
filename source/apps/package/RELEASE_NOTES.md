# Release Notes — Standalone Radio Apps 1.0.14

| | |
|---|---|
| Version | 1.0.14 |
| Supported devices | UE Smart Radio, Squeezebox Radio |
| Required firmware | Community Firmware 9.0.2 r17160 |
| Installation | UE Smart Radio Toolkit 1.0.50, or manually (see `README.md` in the package) |

## Summary

Standalone Radio Apps adds internet radio, streaming services and AirPlay to the radio. The apps run on the radio and
require no music server. The package also updates the Home menu and icons and replaces several firmware programs with
corrected versions.

## Apps

| App | Location on the radio | Account |
|---|---|---|
| Live Radio | Home | None |
| iHeartRadio | Home > Live Radio | None |
| SiriusXM | Home > Live Radio | SiriusXM account required |
| LiveOne | Home > On-Demand | Optional |
| Pandora | Home > On-Demand | Pandora account required (free or paid) |
| SoundCloud | Home > On-Demand | None |
| Bandcamp | Home > On-Demand | None |
| AirPlay | Settings > AirPlay | None |
| Standalone Base | Settings > Standalone Base | None |

### Live Radio

- Sources: My Radio Stations, iHeartRadio, TuneIn, Radio Browser, RadioFeeds UK & Ireland and SiriusXM.
- Search covers iHeartRadio, Radio Browser and TuneIn. On a radio signed in to SiriusXM, it also returns SiriusXM
  channels, by name or by channel number.
- Radio Browser: Search, Popular, All stations, and selection by country.
- Press and hold a station to save it to My Radio Stations or to Preset 1 to 6.
- The preset buttons play their stations.

### iHeartRadio

- Near Me (by state and city), Genres and Search.
- Stations in the United States.

### SiriusXM

- Sign in on the radio with a SiriusXM username and password.
- Channels, Favorites, Categories and Search by channel name or number.
- Press + on a channel to add it to Favorites.

### LiveOne

- Plays without an account. Sign-in is optional. Some stations require a paid LiveOne account.
- Genres, Search and My Presets.
- The Forward button skips to the next song. The number of skips per station is limited.

### Pandora

- Requires a Pandora account, free or paid. Sign in under Pandora > Settings.
- My Stations, Shuffle, Browse and Search. A station selected from Browse or Search is added to the account.
- Thumbs Up, Thumbs Down and "I'm tired of this song" for the current song.
- The Forward button skips to the next song, within Pandora's skip limit. Advertisements cannot be skipped.
- Station order can be set to Pandora's order or A to Z.
- Playback stops with "Still listening?" after a period without input, as set by the Pandora account.

### SoundCloud

- Plays without an account.
- Discover, Charts, Search (tracks, artists, playlists) and My Presets.
- A list plays track after track. At the end of a list, similar tracks follow.
- The Forward button skips to the next track.
- Sound can be set to Higher or Lower under Settings.
- Tracks that SoundCloud offers only to signed-in listeners are not listed.

### Bandcamp

- Plays without an account.
- Discover by genre: Best-selling, New arrivals, Surprise me.
- Bandcamp Weekly: the latest shows, with each song title shown as it plays. A show interrupted by the network resumes
  from where it stopped.
- Search (artists, albums, tracks), artist pages and My Presets.
- An album plays from the selected track. A list of albums plays album after album.
- The Forward button skips to the next track.

### AirPlay

- The radio is an AirPlay audio receiver (AirPlay 1).
- The receiver uses a 5-second start buffer. Sound starts about 5 seconds after playback starts on the sending device,
  and again after a pause or a skip.
- Shows the title, artist, album and cover of the current song.
- The volume control of the sending device sets the radio's volume.
- AirPlay can be turned on or off and the radio's AirPlay name changed under Settings > AirPlay.

### Standalone Base

- Extended Storage, Web Access and Custom Firmware Updates under Settings > Standalone Base.
- Web Access provides a configuration page served by the radio. A browser is paired with a code shown on the radio.
- The configuration page includes: Virtual Radio (the radio's display and controls in the browser), management of My
  Radio Stations, system performance, system logs, applets, configuration backup and restore, and firmware updates.

## Home Menu

- Home contains Now Playing, Live Radio, On-Demand and Settings.
- Live Radio contains My Radio Stations, Search, iHeartRadio, TuneIn, Radio Browser, RadioFeeds UK & Ireland and
  SiriusXM.
- On-Demand contains LiveOne, Pandora, SoundCloud and Bandcamp.

## Component Versions

Standalone Base 0.1.37, Standalone Radio 0.1.32, SiriusXM 0.1.71, iHeartRadio 0.1.18, Pandora 0.1.22, LiveOne 0.1.29,
AirPlay 0.1.46, SoundCloud 0.1.2, Bandcamp 0.1.2.

## Installation

Install with the UE Smart Radio Toolkit, or follow `README.md` in the package.
