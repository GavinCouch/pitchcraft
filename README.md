# Pitchcraft

Pitchcraft is an idea for a music practice app that listens as you play. It starts with an on-device tuner, then goes further: it helps you find where a performance drifts in pitch or timing and gives you a useful place to start practicing.

This project is at the concept stage. The features below are ideas, not working software yet.

## The idea

### Tune your instrument

Use the device microphone and on-device machine learning to detect a played note and show how far it is sharp or flat in cents. Instrument presets and alternate tunings could make it easy to find the right target, while a reference tone could help with tuning by ear.

### Practice a song

Choose a song or provide a reference melody, set a tempo, and play it live. Pitchcraft would compare the performance with that reference and show where notes were early or late and how far their pitches were from the target. Afterward, a timeline could mark the passages that need attention, with specific suggestions such as slowing down a difficult transition or practicing a note that consistently comes in sharp.

The goal is feedback a musician can act on, not just a score. A clear reference is important: timing feedback depends on the expected rhythm and tempo, and pitch feedback depends on the intended notes.

## More ideas

- **Loop a passage:** Replay a marked section and practice it repeatedly without starting the whole song over.
- **Build up to tempo:** Start a passage slowly and increase the tempo as playing becomes more consistent.
- **Track practice over time:** Compare pitch and timing trends across sessions and see which passages are improving.
- **Target recurring problems:** Suggest short exercises based on patterns, such as rushing transitions or playing sustained notes flat.
- **Practice with a metronome:** Use an adjustable click or count-in to establish the beat before playing.
- **Make feedback easier to trust:** Show when the microphone signal is noisy or the app is uncertain, and allow users to correct the reference or ignore a mistaken detection.

## Direction and open questions

Pitchcraft should aim to process audio on the device and let users choose whether to save recordings. Early versions could focus on one instrument playing one note at a time before exploring chords, accompaniment, or multiple instruments. The instruments, platforms, reference-song format, and approach to machine learning still need to be decided and tested.
