# Pitchcraft

<img src="assets/pitchcraft-logo.png" alt="Pitchcraft logo" width="480">

Pitchcraft is an idea for a music practice app that listens as you play. It starts with an on-device tuner, then goes further: it helps you find where a performance drifts in pitch or timing and gives you a useful place to start practicing.

This project is at the concept stage. The features below are ideas, not working software yet.

## The idea

### Tune your instrument

Use the device microphone and on-device machine learning to detect a played note and show how far it is sharp or flat in cents. Instrument presets and alternate tunings could make it easy to find the right target, while a reference tone could help with tuning by ear.

### Practice a song

Choose a song or provide a reference melody, set a tempo, and play it live. Pitchcraft would compare the performance with that reference and show where notes were early or late and how far their pitches were from the target. Afterward, a timeline could mark the passages that need attention, with specific suggestions such as slowing down a difficult transition or practicing a note that consistently comes in sharp.

The goal is feedback a musician can act on, not just a score. A clear reference is important: timing feedback depends on the expected rhythm and tempo, and pitch feedback depends on the intended notes.

## First version plan

The first version will focus on one person playing single notes on a guitar, with Android as the first platform. This scope gives the team a way to test the core experience before supporting more instruments and platforms.

1. **Tune:** Play one string at a time and see the detected note and how far it is sharp or flat. Show when the sound is too noisy or uncertain to judge.
2. **Practice a melody:** Choose from a small set of original or appropriately licensed melodies, set a tempo, and play with a count-in and metronome. Afterward, review missed or different notes, early or late starts, and pitch deviations. Slow down and retry a marked passage.
3. **Play Musical Detective:** Listen to a short phrase and find the notes by ear. Replay it, slow it down, or reveal a note when stuck.
4. **Keep basic progress:** Save settings and completed exercises on the device. No account is needed. Audio processing is intended to happen on the device, and recordings should only be saved when the player chooses.

Feedback should distinguish a wrong note from a note that is slightly sharp or flat and avoid confident judgments when the signal is unclear. Fixed-tempo exercises with known reference notes will keep the first version manageable. Test metronome playback and microphone capture together, since the click may be picked up by the microphone.

### Build order

1. Test pitch detection on real Android phones and guitars, including quiet and noisy conditions.
2. Build one complete path from tuning to playing and reviewing a short exercise.
3. Add passage retry and Musical Detective using the same note detection and exercise data.
4. Test with musicians, improve unreliable feedback, and prepare an Android beta.

Full-song uploads, chords, multiple instruments at once, adaptive accompaniment, generated duets, accounts, and social challenges are ideas for later.

## Proposed tech stack

| Area | Technology | Purpose |
| --- | --- | --- |
| App | Flutter and Dart | Interface, navigation, practice flow, and exercise logic |
| First platform | Android | Develop and test the first release across the team's computers |
| Audio capture | Android AudioRecord with Kotlin | Capture microphone audio for on-device analysis |
| Platform integration | Flutter platform channels | Pass detected notes, pitch, timing, and confidence to Dart |
| Pitch detection | On-device ML model, to be selected | Estimate the pitch of individual notes |
| ML runtime | LiteRT, if compatible with the selected model | Run a suitable model on the device |
| Exercise content | Bundled JSON | Store reference notes, timing, and hints |
| Local storage | SQLite with `sqflite` | Save settings and practice progress on the device |
| Collaboration | Git and GitHub | Source control, reviews, and planning |

The audio lead will compare candidate ML models with a conventional pitch-detection baseline such as YIN on real devices before choosing a model. Accuracy, responsiveness, battery use, and confidence reporting will guide the choice. Flutter keeps an iOS version possible later, although building and releasing it will require access to a Mac.

## Team roles

- **Gavin Couch, App and Product Lead:** Own the Flutter screens, navigation, permissions, accessibility, local settings, and beta release process. Coordinate the overall player experience.
- **Aditya, Audio and ML Lead:** Own microphone integration, pitch and note-onset detection, model evaluation, confidence handling, and audio performance on Android devices.
- **Eric Chau, Music and Practice Lead:** Own the exercise content and reference format, practice matching and feedback logic, Musical Detective, and testing with musicians.

The team should agree early on the exercise format and the data returned by the audio engine so the app, audio, and practice work can progress together.

## More ideas

- **Loop a passage:** Replay a marked section and practice it repeatedly without starting the whole song over.
- **Build up to tempo:** Start a passage slowly and increase the tempo as playing becomes more consistent.
- **Track practice over time:** Compare pitch and timing trends across sessions and see which passages are improving.
- **Target recurring problems:** Suggest short exercises based on patterns, such as rushing transitions or playing sustained notes flat.
- **Practice with a metronome:** Use an adjustable click or count-in to establish the beat before playing.
- **Make feedback easier to trust:** Show when the microphone signal is noisy or the app is uncertain, and allow users to correct the reference or ignore a mistaken detection.

## Future ideas

These are possibilities to explore after the core tuning and song practice experience. They are not built or promised features.

- **Play a duet with yourself:** Record a melody or rhythm and have Pitchcraft create a second part to play against, starting with a simple harmony and increasing the difficulty over time.
- **A band that follows you:** Play with a virtual band that listens and adjusts to changes in your tempo. Switch roles to practice following the band instead.
- **Turn mistakes into exercises:** Take a difficult transition from a song and create short variations that practice the same musical idea, then return to the original passage.
- **Finish the phrase:** Hear the start of a melody and improvise an ending. Play it back and explore ways to make the phrase feel resolved, open-ended, or more rhythmic.
- **Copy the feel:** Compare a mechanical performance of a phrase with an expressive one, then try to match the timing, note lengths, and dynamics. Use the differences to explore expression rather than declare a single correct interpretation.
- **Practice disguise:** Find exercises based on the rhythms, intervals, or transitions in a song you care about, so the skills you practice connect directly to that song.
- **Jam with another instrument:** Play a riff or phrase and hear another instrument answer. Start with call and response and build toward a longer improvisation.
- **Develop your own ideas:** Hum or play a melody, find its notes, and save it as a starting point for a longer piece.
- **Challenge a friend:** Send a short phrase for a friend to play by ear, harmonize, or answer. Each response can become the next prompt in an asynchronous musical conversation.

## Direction and open questions

The first version's guitar and Android focus is a starting point. The team still needs to test the pitch model, decide the details of the reference format, and learn which instruments and platforms to support next.
