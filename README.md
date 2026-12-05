# Pitchcraft

<img src="assets/pitchcraft-logo.png" alt="Pitchcraft logo" width="480">

I'm creating Pitchcraft to help people get more out of playing an instrument. The idea is simple: listen as someone plays, help them hear where they can improve, and give them a reason to keep practicing.

Pitchcraft starts with a tuner, but my ambition is to go further. I want a musician to be able to play a melody, see where their pitch or timing drifted, and practice the passage that needs attention. As the product grows, I want practice to feel more like playing music and less like repeating drills.

We're starting with an Android preview of the player experience. It shows sample tuner and practice feedback and lets you save a starting tempo. Live audio and exercise analysis are part of our first-version plan.

## Why Pitchcraft

Learning an instrument takes practice, but it is not always obvious what to work on when a passage does not sound right. A player might hear that something is off without knowing which note was sharp, where the rhythm slipped, or how to improve it.

I want Pitchcraft to make that next step clearer. A tuner can help a musician get ready to play; the practice experience can help them understand the performance itself. Over time, I see room for ear training, creative challenges, and playing alongside other parts as well.

## Our first version

We plan to start on Android with guitar and single-note melodies. That gives us a focused way to test whether our feedback is useful before expanding to more instruments and types of music.

- **Tuner:** Play one string at a time and see the detected note and how far it is sharp or flat. When the sound is too noisy or uncertain, the app should say so.
- **Melody practice:** Choose a short original or appropriately licensed melody, set a tempo, and play with a count-in and metronome. Afterward, review missed or different notes, early or late starts, and pitch deviations. Slow down and retry a marked passage.
- **Musical Detective:** Listen to a short phrase and find the notes by ear. Replay it, slow it down, or reveal a note when stuck.
- **Local progress:** Save settings and completed exercises on the device without an account. We intend to process audio on the device and save recordings only when the player chooses.

We want feedback to be specific and trustworthy. The app should distinguish a wrong note from one that is slightly out of tune and avoid confident judgments when the signal is unclear. We will begin with known melodies at a fixed tempo and test how well microphone capture works alongside the metronome.

### How we plan to get there

1. Test pitch detection on real Android phones and guitars in quiet and noisy conditions.
2. Build one complete experience from tuning to playing and reviewing a short exercise.
3. Add passage retry and Musical Detective using the same note detection and exercise data.
4. Test with musicians, improve unreliable feedback, and prepare an Android beta.

### Run the Android preview

Set up Flutter and the Android SDK, then connect an Android device or start an emulator. Run these commands from the repository root.

```sh
flutter pub get
flutter run
```

Run `flutter analyze` and `flutter test` to check the Dart code and player flows.

## Where I want to take Pitchcraft

The first release is a starting point. These are ideas I would like to explore as we learn from musicians, not features we have built or committed to delivering:

- **A band that follows you:** Play with a virtual band that adjusts to your tempo, then switch roles and practice following the band.
- **Play a duet with yourself:** Record a melody or rhythm and play against a second part based on it.
- **Turn mistakes into exercises:** Create short variations around a difficult transition, then return to the original passage.
- **Practice disguise:** Find exercises that use the rhythms, intervals, or transitions in a song you care about.
- **Finish the phrase:** Hear the start of a melody, improvise an ending, and explore different ways to shape it.
- **Copy the feel:** Compare performances of a phrase and experiment with timing, note lengths, and dynamics.
- **Jam with another instrument:** Play a phrase and hear another instrument answer, building from call and response toward improvisation.
- **Develop your own ideas:** Hum or play a melody, find its notes, and save it as a starting point for a longer piece.
- **Challenge a friend:** Send a phrase for someone to play by ear, harmonize, or answer in an asynchronous musical conversation.
- **See progress over time:** Compare takes and identify passages or patterns that are improving.

Full-song uploads, chords, multiple instruments at once, generated accompaniment, accounts, and social features are outside our first-version scope.

## Proposed tech stack

We chose Flutter so the team can work on the app across different computers. Android will be our first platform, with iOS as a possible future release.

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

Before choosing a pitch model, we plan to compare candidates with a conventional baseline such as YIN on real devices. Accuracy, responsiveness, battery use, and confidence reporting will guide that decision. Building and releasing an iOS version will eventually require access to a Mac.

## Our team

- **Gavin Couch, App and Product Lead:** I lead the player experience, Flutter screens, navigation, permissions, accessibility, local settings, and beta release process.
- **Aditya, Audio and ML Lead:** Aditya leads microphone integration, pitch and note-onset detection, model evaluation, confidence handling, and Android audio performance.
- **Eric Chau, Music and Practice Lead:** Eric leads exercise content and reference formats, practice matching and feedback, Musical Detective, and testing with musicians.

We will agree on the exercise format and the data returned by the audio engine early so each part of the product can be developed together.
