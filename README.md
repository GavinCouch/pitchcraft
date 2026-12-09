# Pitchcraft

<img src="assets/pitchcraft-logo.png" alt="Pitchcraft logo" width="480">

Pitchcraft helps musicians get more out of their practice. The idea is simple: listen as someone plays, show them where they can improve, and give them a reason to keep playing.

We start with a tuner, but the goal goes beyond tuning. We want musicians to play a melody, see where their pitch or timing drifts, and work on the passages that need attention. As Pitchcraft develops, we want practice to feel less like repeating drills and more like making music.

Pitchcraft is currently in the planning stage. The features and technologies described here represent our plans, not finished software.

## Why Pitchcraft

Learning an instrument takes practice, but figuring out what to practice is not always easy. A passage might sound off, but knowing exactly which note is wrong, where the timing slips, or what to work on next is another matter.

Pitchcraft aims to make that process easier. A tuner helps musicians get ready to play, while our practice tools help them understand how they actually perform. We also see opportunities to bring ear training, creative exercises, and playing along with other instruments into the experience.

## Our first version

We start with Android, guitar, and single-note melodies. Keeping the initial scope focused gives us room to test the audio engine and make sure our feedback is actually useful before expanding to other instruments and styles of music.

- **Tuner:** Play one string at a time and see the detected note and how far it is sharp or flat. If the audio is too noisy or the detection is uncertain, the app communicates that rather than guessing.
- **Melody practice:** Choose a short original or appropriately licensed melody, set a tempo, and play along with a count-in and metronome. After each attempt, review missed or incorrect notes, early or late starts, and pitch deviations. Mark a difficult passage, slow it down, and try again.
- **Musical Detective:** Listen to a short phrase and figure out its notes by ear. Replay it, slow it down, or reveal a note when needed.
- **Local progress:** Save settings and completed exercises directly on the device without requiring an account. Audio processing stays on-device, and recordings are saved only when the player chooses to keep them.

Reliable feedback is a priority. Pitchcraft needs to distinguish an incorrect note from one that is simply a little out of tune, and it should never make confident judgments when the audio signal is unclear. We begin with known melodies at fixed tempos and test microphone capture under different conditions, including when the metronome is playing.

### How we get there

1. Test pitch detection on real Android phones and guitars in both quiet and noisy environments.
2. Build a complete experience that takes a player from tuning to performing and reviewing a short exercise.
3. Add passage retries and Musical Detective using the same note detection and exercise data.
4. Test with musicians, address unreliable feedback, and prepare an Android beta.

## Where we take Pitchcraft

The first release gives us a foundation for a much broader practice experience. We have several ideas we want to explore as we learn what musicians find useful:

- **A band that follows you:** Play with a virtual band that adjusts to your tempo, then switch roles and practice keeping up with the band.
- **Play a duet with yourself:** Record a melody or rhythm and play a second part alongside it.
- **Turn mistakes into exercises:** Build short variations around a difficult transition, then return to the original passage.
- **Practice disguise:** Practice the rhythms, intervals, and transitions found in a song you enjoy without simply repeating the song itself.
- **Finish the phrase:** Hear the beginning of a melody, improvise an ending, and experiment with different ways to complete it.
- **Copy the feel:** Compare different performances of the same phrase and experiment with timing, note lengths, and dynamics.
- **Jam with another instrument:** Play a phrase and hear another instrument respond, starting with call and response and eventually exploring improvisation.
- **Develop your own ideas:** Hum or play a melody, identify its notes, and save it as the starting point for a longer piece.
- **Challenge a friend:** Send someone a phrase to play by ear, harmonize, or answer through an asynchronous musical exchange.
- **See progress over time:** Compare different attempts and identify which passages and techniques are improving.

We keep the first version focused. Full-song uploads, chords, simultaneous multi-instrument detection, generated accompaniment, accounts, and social features remain outside its scope.

## Proposed tech stack

We use Flutter so the team can develop the app across different computers and environments. Android is our first platform, with iOS as a possible future release.

| Area | Technology | Purpose |
| --- | --- | --- |
| App | Flutter and Dart | Interface, navigation, practice flow, and exercise logic |
| First platform | Android | Develop and test the first release |
| Audio capture | Android AudioRecord with Kotlin | Capture microphone audio for on-device analysis |
| Platform integration | Flutter platform channels | Pass detected notes, pitch, timing, and confidence to Dart |
| Pitch detection | On-device ML model, to be selected | Estimate the pitch of individual notes |
| ML runtime | LiteRT, if compatible with the selected model | Run a suitable model on the device |
| Exercise content | Bundled JSON | Store reference notes, timing, and hints |
| Local storage | SQLite with `sqflite` | Save settings and practice progress on the device |
| Collaboration | Git and GitHub | Source control, reviews, and planning |

Before settling on a pitch detection model, we compare different candidates against a conventional baseline such as YIN using recordings from real devices. Accuracy, responsiveness, battery consumption, and confidence reporting all factor into our decision.

Android comes first. An eventual iOS release also requires access to a Mac for building and testing.

## Our team

- **Gavin Couch, App and Product Lead:** Gavin leads the player experience, Flutter screens, navigation, permissions, accessibility, local settings, and beta release process.
- **Aditya, Audio and ML Lead:** Aditya leads microphone integration, pitch and note-onset detection, model evaluation, confidence handling, and Android audio performance.
- **Eric Chau, Music and Practice Lead:** Eric leads exercise content and reference formats, practice matching and feedback, Musical Detective, and testing with musicians.

We coordinate around a shared exercise format and a common data interface for the audio engine. This keeps the app, audio processing, and practice features working together as the project develops.
