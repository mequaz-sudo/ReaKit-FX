# Open-source libraries and models for music theory and key/chord detection (MIDI and audio): licence and embeddability for a free, closed-licence REAPER extension

Research date: 2026-12-21. Licences were checked against each repo's own LICENSE/COPYING file on `raw.githubusercontent.com` (default branch, fetched on that date) unless stated otherwise. GitHub API metadata (stars, last push) could not be fetched from this session, so maintenance status is only given where a source states it.

Distribution target: "EON Free Licence" (free of charge, no resale or redistribution, source not necessarily published). This is **not** an open-source licence. So:
- **Permissive** (MIT, BSD, ISC, Apache-2.0): can be embedded. Keep the copyright and licence notices. Apache-2.0 also needs the NOTICE file and statements of changes.
- **LGPL**: usable only with dynamic linking, the licence text included, and users able to swap the library.
- **GPL-2/3 and AGPL-3**: cannot be linked into a closed binary. The whole product would have to be released under the GPL.
- **CC BY-NC-SA model weights**: "non-commercial" is not the same as "free of charge". ShareAlike would also require the weights, and arguably the derived work, to carry BY-NC-SA, which clashes with a no-redistribution licence. Avoid unless the rights-holder gives permission in writing.

---

## Q1. Theory and MIDI side: libraries and symbolic key-finding algorithms

### Takeaway
All the mainstream theory libraries are permissive, except mingus (GPL-3). Tonal (MIT, JS/TS) is the best reference design for chord and scale naming and is easy to port to Lua or C++. Teoria (MIT) and pychord (MIT) are smaller alternatives. music21 (BSD-3) is the richest reference, including its key-finding implementations, but it is Python, so it is for reference or porting only. Key-finding from MIDI should be implemented in-house. The algorithms (Krumhansl-Schmuckler correlation with Krumhansl-Kessler, Temperley/Kostka-Payne or Aarden profiles, or Temperley's Bayesian model) are published and short: tens of lines.

### Cited Findings
- **Tonal (tonal.js)**: the package.json `"license": "MIT"`. The README says: "The library and its documentation: MIT License (docs/LICENSE). The code of the docs site and its apps (`site/`): AGPL-3.0". Only the library is MIT. Do not copy anything from `site/`. — [tonal README](https://raw.githubusercontent.com/tonaljs/tonal/main/README.md); [packages/tonal/package.json](https://raw.githubusercontent.com/tonaljs/tonal/main/packages/tonal/package.json)
- **music21**: BSD-style licence. "Copyright (c) 2006-2026 Michael Scott Asato Cuthbert. Redistribution and use in source and binary forms, with or without modification, are permitted provided that…". The copyright year runs to 2026, so it is actively maintained. — [music21 LICENSE](https://raw.githubusercontent.com/cuthbertLab/music21/master/LICENSE)
- **mingus (python-mingus)**: "GNU GENERAL PUBLIC LICENSE Version 3, 29 June 2007". — [mingus LICENSE](https://raw.githubusercontent.com/bspaans/python-mingus/master/LICENSE)
- **Teoria**: MIT. "Copyright (c) 2015 Jakob Miland… Permission is hereby granted, free of charge…". — [teoria LICENSE](https://raw.githubusercontent.com/saebekassebil/teoria/master/LICENSE)
- **pychord**: "The MIT License (MIT) Copyright (c) 2015". — [pychord LICENSE](https://raw.githubusercontent.com/yuma-m/pychord/main/LICENSE)
- **Krumhansl-Kessler profiles**: derived from probe-tone experiments with listeners who had at least five years of formal training. Krumhansl-Schmuckler correlation with these profiles is reported to sometimes pick the dominant as the tonic. — [Bohrium summary of "What's Key for Key? The Krumhansl-Schmuckler Key-Finding Algorithm Reconsidered" (Temperley 1999)](https://www.bohrium.com/paper-details/what-s-key-for-key-the-krumhansl-schmuckler-key-finding-algorithm-reconsidered/813284026071646209-7982); [Temperley, Bayesian key-finding PDF](https://music.informatics.indiana.edu/courses/I546/pdf/temperley.pdf)
- **Temperley's Kostka-Payne profiles and Bayesian model**: built from, and tested on, the Kostka-Payne textbook corpus. In Temperley's earlier analysis, the K-S-style method matched 751 of 896 segments (83.8%). A figure of about 87.7% on Kostka-Payne excerpts and 83.3% on Bach fugue subjects is reported, but that summary does not tie it clearly to the Bayesian model alone. — [Temperley PDF (Indiana course reading)](https://music.informatics.indiana.edu/courses/I546/pdf/temperley.pdf); [Springer chapter](https://rd.springer.com/chapter/10.1007/978-3-540-31807-1_14)
- **Aarden profiles**: derived from pitch-class distributions in the Essen folksong collection. That is a different corpus, so accuracy figures across profile sets are not directly comparable. — [gcris.ieu.edu.tr paper](https://gcris.ieu.edu.tr/bitstream/20.500.14365/5333/1/5333.pdf)
- **Essentia's `Key` algorithm** ships with these named profile sets: `diatonic, krumhansl, temperley, temperley2005, weichai, tonictriad, thpcp, shaath, gomez, noland, edma, edmm, bgate, braw`. This is a useful checklist of profile sets to implement. The profile numbers are published in papers, and numeric tables are generally not copyrightable, but take them from the papers rather than from the AGPL source. — [essentia src/algorithms/tonal/key.cpp](https://raw.githubusercontent.com/MTG/essentia/master/src/algorithms/tonal/key.cpp)

### Inferences
- Chord naming (pitch-class set to name, with root, quality, extensions, inversions and slash bass) is template lookup plus a scoring rule. Tonal's ChordType dictionary and detection logic (`Chord.detect`) is a clean MIT reference. Port the design and dictionary to C++ or Lua with attribution, or write it from scratch.
- For key-finding on MIDI, use duration-weighted pitch-class histograms, correlated against 24 rotated profiles. Offer KK, Temperley-Kostka-Payne and Aarden as user options, and add windowed analysis for modulations. This runs in microseconds, so it fits a REAPER Lua/EEL script or a native extension.
- Do not use mingus code (GPL-3).

### Gaps
- No single study compares KK, Temperley, Aarden and Bayesian profiles on one shared MIDI test set. Accuracy figures are corpus-specific.
- I did not verify Tonal's latest release date or commit activity (the GitHub API was unavailable). The copyright years in music21's LICENSE are the only maintenance signal confirmed.

---

## Q2. Audio side: classic DSP libraries (Essentia, Chordino/NNLS Chroma, libKeyFinder, madmom, aubio, librosa)

### Takeaway
The best classic C++ chord and key code is all copyleft: Essentia (AGPL-3 or a paid commercial licence), NNLS Chroma/Chordino (GPL-2), libKeyFinder (GPL-3) and aubio (GPL-3). None of these can be linked into the EON closed binary. madmom's source code is BSD, but all of its trained models are CC BY-NC-SA 4.0. librosa (ISC) is permissive, but it is Python, so use it as a porting reference for CQT and chroma. The realistic route is to reimplement published algorithms ourselves: NNLS approximate transcription (Mauch & Dixon 2010), HPCP, key profiles and HMM decoding.

### Cited Findings
- **Essentia**: the README says it is "released under the Affero GPLv3 license", and COPYING.txt is the GNU AGPL text. The licensing doc says: "Essentia is available under an open licence, Affero GPLv3, for non-commercial applications… licence it under a commercial licence. Contact Music Technology Group (UPF)". Essentia models: "All the models are available under the CC BY-NC-SA 4.0 license for non-commercial use, and are also available under a proprietary license upon request." — [Essentia README](https://raw.githubusercontent.com/MTG/essentia/master/README.md); [Essentia licensing_information.rst](https://raw.githubusercontent.com/MTG/essentia/master/doc/sphinxdoc/licensing_information.rst)
- **Essentia's dependencies**: FFTW (GPL; can be replaced with KissFFT or Accelerate). Its NNLS Chroma algorithms come from the GPL NNLS Chroma plugin ("Alternatively, Essentia's ConstantQ and HPCP native algorithms should provide equivalent results"). FFmpeg and TagLib are LGPL. The VAMP SDK is MIT. — [Essentia licensing_information.rst](https://raw.githubusercontent.com/MTG/essentia/master/doc/sphinxdoc/licensing_information.rst)
- **Essentia.js** is also AGPL-3 ("GNU AFFERO GENERAL PUBLIC LICENSE Version 3"). — [essentia.js LICENSE](https://raw.githubusercontent.com/MTG/essentia.js/master/LICENSE)
- **NNLS Chroma / Chordino (Vamp)**: COPYING is "GNU GENERAL PUBLIC LICENSE Version 2, June 1991". How it works: a constant-Q log-frequency spectrum with 3 bins per semitone, then tuning estimation and running standardisation (spectral whitening). Next comes NNLS approximate transcription against a dictionary of harmonic notes whose harmonics decay geometrically (spectral shape default 0.7). The semitone spectrum is then mapped to treble and bass chroma. "The default settings… are those used for Matthias Mauch's 2010 MIREX submissions." — [nnls-chroma COPYING](https://raw.githubusercontent.com/c4dm/nnls-chroma/master/COPYING); [nnls-chroma README](https://raw.githubusercontent.com/c4dm/nnls-chroma/master/README)
- **NNLS approach, accuracy**: Mauch & Dixon (ISMIR 2010) report top results of about 80% with NNLS chroma, and up to +12 percentage points on "difficult" chords. Mauch's thesis reports 73% (and elsewhere 74% cited as best MIREX 2009) for an earlier method, and 79–81% for the NNLS and combined methods. These figures come from search summaries. I did not read the PDF tables directly. — [Mauch PhD thesis](https://webspace.eecs.qmul.ac.uk/s.e.dixon/phd/MatthiasMauch-PhD-Thesis.pdf); [ISMIR 2010 paper (zenodo)](https://zenodo.org/record/1416598); [musicmachinery summary](https://musicmachinery.com/2010/08/10/approximate-note-transcription-for-the-improved-identification-of-difficult-chords/)
- **libKeyFinder**: "a small C++11 library for estimating the musical key of digital audio… published under the GNU General Public License version 3 or later." It was written by Ibrahim Shaath in 2011. Maintenance passed to the Mixxx team in 2020, and Mixxx has used it since version 2.3. It depends on FFTW3. The LICENSE file in both mixxxdj/libkeyfinder and the original ibsh/libKeyFinder is GPL-3. — [libkeyfinder README](https://raw.githubusercontent.com/mixxxdj/libkeyfinder/main/README.md); [LICENSE](https://raw.githubusercontent.com/mixxxdj/libkeyfinder/main/LICENSE)
- **madmom**: "This software package contains source code files and data/model files… all source code files are published under [BSD-style 2-clause text]… All model and data files are distributed under the following license: Creative Commons Attribution-NonCommercial-ShareAlike 4.0". The separate madmom_models repo is also CC BY-NC-SA 4.0. — [madmom LICENSE](https://raw.githubusercontent.com/CPJKU/madmom/main/LICENSE); [madmom_models LICENSE](https://raw.githubusercontent.com/CPJKU/madmom_models/master/LICENSE)
- **aubio**: COPYING is "GNU GENERAL PUBLIC LICENSE Version 3". — [aubio COPYING](https://raw.githubusercontent.com/aubio/aubio/master/COPYING)
- **librosa**: "ISC License. Copyright (c) 2013--2026, librosa development team. Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted…". Actively maintained (copyright runs to 2026). — [librosa LICENSE.md](https://raw.githubusercontent.com/librosa/librosa/main/LICENSE.md)
- **VAMP SDK** is MIT (per the Essentia licensing doc), so hosting Vamp plugins is permitted. However, shipping a GPL plugin such as Chordino inside the product would still mean distributing GPL code. — [Essentia licensing_information.rst](https://raw.githubusercontent.com/MTG/essentia/master/doc/sphinxdoc/licensing_information.rst)

### Inferences
- **Do not** link Essentia, Chordino/NNLS Chroma, libKeyFinder or aubio. A clean-room reimplementation from the papers (Mauch & Dixon 2010 for NNLS chroma; Gómez 2006 HPCP; key profiles) is allowed, because algorithms are not copyrightable. Do not copy their source. Keep the people who read the GPL code apart from the people who write the implementation, or write from the papers only.
- An optional "bring your own Vamp plugin" bridge is a possible middle path: the user installs Chordino separately, and our extension calls it at arm's length as a separate process or via the user's own Vamp host. This is a legal grey area. If pursued, run it as a separate process and do not bundle the plugin.
- madmom's DSP code (BSD) is a fine porting reference for CQT, deep-chroma framing and CRF/HMM decoders. Its pretrained models must not ship.
- For FFT, use a permissive library: KissFFT (BSD), pffft (BSD-like) or Apple Accelerate. Not FFTW (GPL).

### Gaps
- Essentia's commercial licence price and terms are not public ("contact MTG").
- No accuracy figure was found for libKeyFinder on a standard dataset. Shaath's thesis is linked from the README but was not read.

---

## Q3. Audio side: neural models (Basic Pitch, autochord, BTC, crema, Omnizart, MT3, ChordFormer, ChordMini, ISMIR2019 large-vocab), and ONNX runtimes

### Takeaway
**Spotify Basic Pitch (Apache-2.0) is the standout embeddable model.** Its ONNX file is only about 230 KB. It does polyphonic audio-to-MIDI note transcription, which can feed our own MIDI-side chord and key logic. Several chord models have permissive *code*: BTC (MIT), crema (BSD-2), autochord (Apache-2.0), Omnizart (MIT), ChordMini (MIT) and ISMIR2019-LV (MIT). But the *weights* are trained on copyrighted or non-commercial annotation datasets, and at least one redistributor labels the BTC weights CC BY-NC-SA. The licence status of the weights is often unclear, and that is the real risk. ChordFormer (2025) has the best published numbers, but I found no public code. ONNX Runtime (MIT) or tract (MIT/Apache-2.0) can run small models in C++ or Rust.

### Cited Findings
- **Basic Pitch**: the LICENSE reads "Copyright 2022 Spotify AB, Apache License Version 2.0". It is "a lightweight neural network… for Automatic Music Transcription (AMT)", released with an ICASSP 2022 paper. It ships the TF model plus conversions to "CoreML, TensorFlowLite, and ONNX". The repo's `nmp.onnx` is 230,444 bytes and `nmp.tflite` is 204,448 bytes (measured by download). There is a TypeScript port, basic-pitch-ts, also Apache-2.0. — [basic-pitch LICENSE](https://raw.githubusercontent.com/spotify/basic-pitch/main/LICENSE); [README](https://raw.githubusercontent.com/spotify/basic-pitch/main/README.md); [nmp.onnx](https://raw.githubusercontent.com/spotify/basic-pitch/main/basic_pitch/saved_models/icassp_2022/nmp.onnx); [basic-pitch-ts LICENSE](https://raw.githubusercontent.com/spotify/basic-pitch-ts/main/LICENSE)
- **Basic Pitch footprint**: Spotify reports under 17K parameters and under 20 MB peak memory (for the ICASSP 2022 version; the README says the model has since been improved). — [Spotify Engineering blog](https://engineering.atspotify.com/meet-basic-pitch/); [arXiv 2203.09893](https://arxiv.org/abs/2203.09893)
- **autochord**: Apache-2.0. It "runs the NNLS-Chroma VAMP plugin to extract chroma features… and feeds it to a Bi-LSTM-CRF model in TensorFlow". 25 classes (12 maj, 12 min, N). Depends on GPL NNLS-Chroma for features. — [autochord LICENSE](https://raw.githubusercontent.com/cjbayron/autochord/main/LICENSE); [README](https://raw.githubusercontent.com/cjbayron/autochord/main/README.md)
- **BTC (Bi-directional Transformer for Chord recognition, ISMIR 2019)**: code is "MIT License, Copyright (c) 2019 Jonggwon Park". Trained on Isophonics (221 songs), Robbie Williams (65) and UsPop2002 (185), with audio from online services. 5-fold WCSR: maj-min 82.7±1.0; large-vocab root 83.5, thirds 80.8, triads 75.9, sevenths 71.8, tetrads 65.5, majmin 82.3, MIREX 80.8. The authors say it is "difficult to say that a particular model is the state-of-the-art" because datasets differ. The checkpoints `btc_model.pt` (about 12.15 MB) and `btc_model_large_voca.pt` (about 12.23 MB) are in the repo (measured). — [BTC LICENSE](https://raw.githubusercontent.com/jayg996/BTC-ISMIR19/master/LICENSE); [BTC paper (ar5iv)](https://ar5iv.labs.arxiv.org/html/1907.02698); [arXiv 1907.02698](https://arxiv.org/abs/1907.02698)
- **BTC weights licence (contested)**: a third-party GGUF conversion labels the weights "CC-BY-NC-SA 4.0 — may NOT be used commercially". It cites the chord-annotation terms, which forbid commercial use, and argues "The MIT licence on the [code]" does not cover them. This is a redistributor's interpretation, not a statement by the BTC authors. — [cstr/btc-chords-GGUF model card](https://huggingface.co/cstr/btc-chords-GGUF)
- **crema**: "BSD 2-Clause License, Copyright (c) 2017, Brian McFee". Convolutional and recurrent estimators; outputs JAMS chord annotations; Python/Keras. — [crema LICENSE.md](https://raw.githubusercontent.com/bmcfee/crema/main/LICENSE.md); [README](https://raw.githubusercontent.com/bmcfee/crema/main/README.md)
- **Omnizart**: "MIT License, Copyright (c) 2020 MCTLab". Transcribes pitched instruments, vocal melody, chords, drums and beat. Checkpoints are downloaded separately (`omnizart download-checkpoints`). — [omnizart LICENSE](https://raw.githubusercontent.com/Music-and-Culture-Technology-Lab/omnizart/main/LICENSE); [README](https://raw.githubusercontent.com/Music-and-Culture-Technology-Lab/omnizart/main/README.md)
- **MT3 (Magenta)**: Apache-2.0 LICENSE. Pretrained checkpoints are referenced from the README. It is a T5-based seq2seq model, heavy for in-DAW use. — [mt3 LICENSE](https://raw.githubusercontent.com/magenta/mt3/main/LICENSE); [README](https://raw.githubusercontent.com/magenta/mt3/main/README.md)
- **ChordFormer (arXiv 2502.11840, Feb 2025)**: conformer-based large-vocabulary ACE. WCSR: Root 84.69, Thirds 81.75, MajMin 84.09, Sevenths 72.28, MIREX 83.62, versus CNN+BLSTM at 83.39/80.04/82.62/69.78/81.52. Class-wise accuracy is 0.4471 versus 0.3823. The paper text has no code link, and the arXiv page licence for the paper is CC BY-NC-SA 4.0. — [ChordFormer arXiv HTML](https://arxiv.org/html/2502.11840v1)
- **ChordMini**: the LICENSE reads "MIT License, Copyright (c) 2026 ChordMini contributors". It provides a pure-transformer ChordNet (2E1D) plus BTC variants, trained by pseudo-labelling from the original BTC `btc_model_large_voca.pt` teacher. A community ONNX conversion (MIT card) describes a decoder of about 2.3M parameters, and its note on file sizes mentions 47.4 MB in total, of which 37.8 MB is the CQT stage. The card warns that "Code license and weight license are separate; ONNX conversion does not change the weight license." — [ChordMini LICENSE](https://raw.githubusercontent.com/ptnghia-j/ChordMini/main/LICENSE); [ChordMini README](https://raw.githubusercontent.com/ptnghia-j/ChordMini/main/README.md); [musetric/chordmini-onnx](https://huggingface.co/musetric/chordmini-onnx)
- **ISMIR2019 Large-Vocabulary Chord Recognition (music-x-lab)**: "MIT License, Copyright (c) 2023 Music X Lab". The repo includes pretrained models. — [LICENSE](https://raw.githubusercontent.com/music-x-lab/ISMIR2019-Large-Vocabulary-Chord-Recognition/master/LICENSE); [repo](https://www.github.com/music-x-lab/ISMIR2019-Large-Vocabulary-Chord-Recognition)
- **ONNX Runtime**: "MIT License, Copyright (c) Microsoft Corporation". — [onnxruntime LICENSE](https://raw.githubusercontent.com/microsoft/onnxruntime/main/LICENSE)
- **tract (Sonos, pure-Rust ONNX/TF inference)**: "Licensed under either of Apache License, Version 2.0… or MIT license". — [tract LICENSE](https://raw.githubusercontent.com/sonos/tract/main/LICENSE)

### Inferences
- **Recommended neural path:** Basic Pitch ONNX (230 KB) running in ONNX Runtime (MIT), giving note events. Feed those into our own symbolic chord-naming and key-finding code, the same code used for MIDI. One theory engine then serves both MIDI and audio input. This is fully permissive (Apache-2.0 + MIT), and the model is small enough for near-real-time use on a CPU. The real-time factor was not measured. The model is designed to be lightweight, but it works on windows of a couple of seconds, so it suits "analyse selection/item" better than per-block live use.
- BTC- and ChordMini-style direct chord models give better chord labels from mixed audio, but their weights descend from Isophonics/Billboard-style annotations, and their licence is disputed (see the GGUF card). Embedding them in a free but closed product is a legal risk unless we train our own weights on data we have rights to, for example synthetic audio rendered from MIDI (see the 2025 arXiv paper "Training chord recognition models on artificially generated audio").
- The ONNX Runtime shared library is several MB, and its size depends on the build. A minimal custom build, or tract (Rust), can shrink it. I did not get the exact sizes (see Gaps).
- MT3 and Omnizart are too heavy or TF-dependent for an in-REAPER extension. Use them as reference only.

### Gaps
- No upstream statement of weight licence was found for the BTC, ChordMini, ISMIR2019-LV, Omnizart or crema checkpoints. Only the code LICENSE files were verified. Ask the authors before shipping any of these weights.
- I did not verify that the current Basic Pitch ONNX is still under 17K parameters, or its CPU real-time factor.
- I could not fetch ONNX Runtime release asset sizes (the GitHub API was unavailable to this session).
- I did not check whether the 2025 synthetic-audio chord paper ([arXiv 2508.05878](https://arxiv.org/html/2508.05878v1)) released code or weights.

---

## Q4. Pitch-class and chroma from FFT: the simple approach and expected accuracy versus deep models

### Takeaway
A DSP pipeline we can build ourselves reaches roughly 75–80% MajMin WCSR on pop benchmarks. That pipeline is: log-frequency/CQT spectrum, then tuning estimation, then whitening, then NNLS or HPCP chroma (treble plus bass), then template matching, then HMM/Viterbi smoothing. Deep models such as BTC and ChordFormer reach about 82–84% MajMin. The gap is larger on large-vocabulary sevenths (around 72%) and class-wise accuracy. For *held chords* on a single instrument or clean MIDI-rendered audio, the classic pipeline should be adequate. Deep models matter most for full mixes and rich vocabularies.

### Cited Findings
- State-of-the-art ACE gives WCSR of about 75–87% for a major/minor vocabulary. Several papers note that MIREX results have stagnated (Humphrey & Bello 2015; Scholz et al. 2016). — [DECIBEL, arXiv 2002.09748](https://arxiv.org/pdf/2002.09748); [ISMIR 2016 paper](https://archives.ismir.net/ismir2016/paper/000058.pdf)
- The metric definitions: WCSR is chord symbol recall weighted by song duration. MajMin needs the root and major/minor quality to be correct, with extensions mapped down to their triad. — [DECIBEL, arXiv 2002.09748](https://arxiv.org/pdf/2002.09748)
- NNLS chroma plus HMM (Chordino-style) is reported at about 80% (Mauch & Dixon 2010). The pipeline steps are: CQT with 3 bins per semitone, tuning, whitening, NNLS against a harmonic dictionary, then bass and treble chroma. — [Mauch PhD thesis](https://webspace.eecs.qmul.ac.uk/s.e.dixon/phd/MatthiasMauch-PhD-Thesis.pdf); [nnls-chroma README](https://raw.githubusercontent.com/c4dm/nnls-chroma/master/README)
- Essentia documents that its native ConstantQ and HPCP algorithms "should provide equivalent results" to NNLS Chroma. That is the developers' own claim; I found no benchmark for it. — [Essentia licensing_information.rst](https://raw.githubusercontent.com/MTG/essentia/master/doc/sphinxdoc/licensing_information.rst)
- Deep models: BTC majmin 82.7 (5-fold, Isophonics+RW+UsPop); ChordFormer MajMin 84.09, Sevenths 72.28. — [BTC paper](https://ar5iv.labs.arxiv.org/html/1907.02698); [ChordFormer](https://arxiv.org/html/2502.11840v1)

### Inferences
- **Recommended in-house DSP design:**
  1. Analyse at 11–22 kHz mono, with a 4096–8192 FFT and a hop of about 2048.
  2. Map to log-frequency at 36 bins per octave (permissive FFT).
  3. Estimate global tuning.
  4. Apply spectral whitening (running mean and standard deviation).
  5. Use NNLS or a simplified harmonic-sum to get a semitone spectrum.
  6. Compute bass chroma (roughly 30–250 Hz) and treble chroma (roughly 100–2000 Hz).
  7. Score cosine similarity against templates (maj, min, 7, maj7, m7, sus2/4, dim, aug, N), with bass weighting for inversions.
  8. Smooth with a 24–60-state HMM/Viterbi decode using a self-transition probability around 0.9–0.99, optionally beat-synchronous using REAPER's tempo map.
  9. Run key from the chroma histogram with the same key profiles as the MIDI side.

  This costs well under 1% CPU and runs fully offline on an item in a fraction of real time. It is also portable to EEL2/JSFX for live display.
- Because REAPER projects often contain the MIDI itself, the MIDI path (exact pitch classes) will be far more accurate than any audio path. Audio analysis should be presented as "best-effort".

### Gaps
- I found no published head-to-head of plain HPCP+template+HMM against NNLS chroma on the same dataset in this session. The MIREX results wiki returned HTTP 503, so per-year MIREX scores (for example, Chordino's MIREX submissions) were not retrieved.

---

## Q5. Practical licence conclusions and summary table

### Takeaway
Embed: Tonal (port), Teoria, pychord, music21 (port), librosa (port), madmom source code (port), Basic Pitch + ONNX Runtime/tract, KissFFT/pffft, and our own key-profile and HMM code. Reference only: crema, BTC, ChordMini, Omnizart, MT3, autochord (code permissive, weights unclear or heavy). Avoid: Essentia (AGPL, unless a commercial licence is bought), Chordino/NNLS Chroma (GPL-2), libKeyFinder (GPL-3), aubio (GPL-3), mingus (GPL-3), madmom models and Essentia models (CC BY-NC-SA 4.0), and Tonal's `site/` (AGPL).

### Cited Findings
- Licence texts are cited in Q1–Q3 above. For LGPL, Essentia's doc states that "the original copyright notice as well as a copy of the LGPL has to be supplied. This can be achieved through dynamic linking". — [Essentia licensing_information.rst](https://raw.githubusercontent.com/MTG/essentia/master/doc/sphinxdoc/licensing_information.rst)

### Inferences — Summary table

| Component | Purpose | Language | Licence (verified from file) | Embeddable in free closed binary? | Fit |
|---|---|---|---|---|---|
| Tonal (tonal.js) library | Chord/scale/interval theory, chord detection | TypeScript/JS | MIT (`site/` is AGPL-3.0) | Yes (keep notice; avoid `site/`) | Port design/dictionary to C++/Lua |
| Teoria | Theory (notes, chords, scales) | JS | MIT | Yes | Reference/port |
| pychord | Chord naming/parsing | Python | MIT | Yes | Reference/port |
| music21 | Full theory + key analysis | Python | BSD-3-style | Yes (keep notice) | Reference/port of algorithms |
| mingus | Theory | Python | GPL-3 | No | Avoid |
| KS / Temperley / Aarden / Bayesian key profiles | Symbolic key-finding | Algorithm (papers) | Not copyrightable algorithms; cite papers | Yes (own implementation) | Implement ourselves |
| Essentia (Key, HPCP, ChordsDetection) | Audio key/chord/chroma | C++ | AGPL-3 or paid commercial; models CC BY-NC-SA 4.0 | No (unless commercial licence) | Reference only (algorithm docs); avoid code |
| Essentia.js | Same, WASM | JS/C++ | AGPL-3 | No | Avoid |
| NNLS Chroma / Chordino | Chroma + HMM chords | C++ (Vamp) | GPL-2 | No | Reimplement from Mauch & Dixon 2010 papers; optional user-installed external bridge |
| libKeyFinder | Audio key | C++11 (+FFTW) | GPL-3-or-later | No | Avoid; reference thesis only |
| aubio | Onset/pitch/tempo | C | GPL-3 | No | Avoid |
| madmom code | DSP, deep chroma, CRF decoders | Python/Cython | BSD-2-style | Yes (port) | Port algorithms |
| madmom models | Pretrained chord/key/beat nets | data | CC BY-NC-SA 4.0 | No | Avoid |
| librosa | CQT, chroma, HPSS | Python | ISC | Yes | Port reference |
| Spotify Basic Pitch | Polyphonic audio-to-MIDI (notes, bends) | Python/TS; ONNX/TFLite/CoreML model (~230 KB ONNX) | Apache-2.0 | Yes (include LICENSE/NOTICE) | **Embed** (ONNX) |
| autochord | Chord recognition (25 classes) | Python/TF + NNLS Vamp | Apache-2.0 (but depends on GPL NNLS Chroma) | Code yes, pipeline no | Reference only |
| BTC (ISMIR 2019) | Transformer chord recognition (maj/min & 170-class) | PyTorch (~12 MB checkpoints) | Code MIT; weights unclear, labelled CC BY-NC-SA by third party | Code yes; weights risky | Reference; retrain on own data |
| crema | CNN/RNN chord estimator | Python/Keras | BSD-2 | Code yes; weights unverified | Reference |
| ChordMini | ChordNet/BTC chord models | PyTorch (ONNX conversion exists) | Code MIT; weights derived from BTC teacher | Code yes; weights risky | Reference / candidate if weights cleared |
| ISMIR2019 LV Chord Recognition | Large-vocab chord recognition | Python | MIT | Code yes; weights unverified | Reference |
| ChordFormer (2025) | Conformer large-vocab ACE (MajMin 84.09) | Paper only | No code found | n/a | Reference (architecture) |
| Omnizart | Multi-task transcription incl. chords | Python/TF | MIT (checkpoints separate) | Code yes; heavy | Reference only |
| MT3 | Multi-instrument transcription | JAX/T5 | Apache-2.0 | Yes but very heavy | Reference only |
| ONNX Runtime | NN inference | C++ | MIT | Yes | **Embed** |
| tract | NN inference | Rust | MIT or Apache-2.0 | Yes | Alternative to ORT |
| FFTW | FFT | C | GPL (commercial licence available) | No | Avoid; use KissFFT/pffft/Accelerate |
| VAMP SDK | Plugin host API | C++ | MIT | Yes | Optional (only for user-installed plugins) |
| FFmpeg / TagLib | Decode/metadata | C | LGPL | With conditions (dynamic link, notices) | Unneeded: REAPER's PCM_source API decodes audio |

### Gaps
- No statement from a lawyer was sought. Whether "free, no-redistribution" use counts as "NonCommercial" under CC BY-NC-SA is unsettled. ShareAlike remains incompatible with closed terms either way.
- The weight licences for most academic chord models are undocumented upstream.
