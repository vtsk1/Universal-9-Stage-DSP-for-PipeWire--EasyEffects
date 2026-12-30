# Scientific Foundation

> **Universal 9-Stage DSP for PipeWire / EasyEffects**\
> **Commissioned by:** `dev@vtsk.dev`\
> **Concept & task definition:** Volodymyr Voitsitskyi\
> **Created with Google AI Ultra:** https://ai.dev/ultra

This document outlines the theoretical, mathematical, and psychoacoustic foundations underlying the audio processing pipeline implemented in `universal-dsp.sh`. Every stage in the signal chain relies on decades of peer-reviewed research in acoustics, digital signal processing (DSP), and human auditory perception.

---

## 1. Psychoacoustics & Equal-Loudness Contours

Human hearing does not perceive all frequencies with equal sensitivity across different sound pressure levels (SPL).

* **Fletcher-Munson Curves (1933) & ISO 226:2003 / ISO 226:2023:**\
  Harvey Fletcher and Wilden A. Munson first mapped the ear's non-linear frequency response. At lower listening volumes, the human ear is significantly less sensitive to low frequencies (bass) and very high frequencies (treble) compared to the midrange ($1\text{--}4\text{ kHz}$), where human speech resides.
* **Application in this project:**\
  The parametric equalizer curve applies a subtle, psychoacoustically balanced compensation—boosting low-end fundamentals ($32\text{--}125\text{ Hz}$) and upper harmonics ($4\text{--}16\text{ kHz}$) while gently attenuating boxy lower-midrange resonances ($\sim 500\text{ Hz}$). This preserves perceived clarity and warmth on compact laptop speakers and headphones without requiring excessive playback volume.

---

## 2. Digital Signal Processing (DSP) & Biquad Equalization

Digital equalization modifies the magnitude and phase spectrum of a discrete-time audio signal.

* **Sampling Theorem:**\
  Formulated by **Harry Nyquist** and **Claude Shannon**, defining the minimum sampling rate ($f_s > 2 f_{\max}$) required to accurately reconstruct continuous analog signals without aliasing.

* **Biquadratic Filters (IIR) & APO Standard:**\
  Robert Bristow-Johnson's *Audio EQ Cookbook* formalized the bilinear transform equations for second-order Infinite Impulse Response (IIR) filters, allowing precise control over center frequency ($f_0$), gain ($G$), and quality factor ($Q$).

  The general transfer function of a digital biquad filter in the $z$-domain is:

  $$
  H(z) = \frac{b_0 + b_1 z^{-1} + b_2 z^{-2}}{1 + a_1 z^{-1} + a_2 z^{-2}}
  $$

* **Application in this project:**\
  The `equalizer#0` stage utilizes 10 stereo-linked `Bell` bands operating in `APO (DR)` (Direct Form) mode over PipeWire's 32-bit floating-point (`Float32`) audio graph, ensuring high dynamic headroom and negligible quantization noise.

---

## 3. Linkwitz-Riley Crossover Filters

When splitting an audio signal into frequency bands (e.g., separating sub-bass from mid/high frequencies), standard Butterworth filters introduce a $+3\text{ dB}$ acoustic peak at the crossover frequency.

* **Siegfried Linkwitz & Russ Riley (1976):**\
  In their landmark AES paper (*"Active Crossover Networks for Noncoincident Drivers"*), they proposed cascading two identical Butterworth filters in series. For a 4th-order Linkwitz-Riley crossover (`LR4`, $24\text{ dB/octave}$):
  1. Both low-pass ($H_{\text{LP}}(s)$) and high-pass ($H_{\text{HP}}(s)$) outputs are strictly **in-phase** ($0^\circ$ or $360^\circ$ phase difference) at the crossover frequency $f_c$.
  2. Each band is attenuated by $-6\text{ dB}$ at $f_c$, so when acoustically summed, they yield a perfectly **flat magnitude response** ($0\text{ dB}$):

     $$
     |H_{\text{LP}}(j\omega)| + |H_{\text{HP}}(j\omega)| = 1
     $$
* **Application in this project:**\
  The `crossover#0` stage establishes a clean phase-coherent boundary around $120\text{ Hz}$, preventing phase cancellation and muddiness between low-end energy and midrange content.

---

## 4. Bauer Stereophonic-to-Binaural Crossfeed

Traditional stereo recordings are mixed for loudspeakers placed at $\pm 30^\circ$ in front of the listener. When played through headphones, complete channel separation ($100\%$ isolation between left and right ears) causes unnatural acoustic localization ("in-head" imaging) and listening fatigue.

* **Benjamin B. Bauer (1961):**\
  In his paper *"Stereophonic Earphones and Binaural Loudspeakers"* (JAES), Bauer modeled the physical acoustic crosstalk of loudspeakers in a room. By feeding a slightly attenuated, low-pass filtered portion of the left channel into the right channel (and vice versa), the brain receives natural **Interaural Time Differences (ITD)** and **Interaural Level Differences (ILD)**.
* **Application in this project:**\
  The `crossfeed#0` stage applies Bauer's model with a cutoff frequency of $f_{\text{cut}} = 700\text{ Hz}$ and a feed level of $4.5\text{ dB}$, restoring a natural, speaker-like soundstage without degrading high-frequency stereo width.

---

## 5. Harmonic Excitation (Psychoacoustic Saturation)

Small speaker drivers and compressed digital audio streams often lack physical extension in the extreme high or low frequencies.

* **Harmonic Synthesis & Missing Fundamental:**\
  Based on the work of **Hermann von Helmholtz** and later psychoacoustic studies on harmonic distortion, adding controlled even- and odd-order harmonics to a signal via non-linear waveshaping increases perceived brightness, "air," and articulation without boosting noise floors as aggressively as pure EQ.
* **Application in this project:**\
  The `exciter#0` stage synthesizes subtle upper harmonics above $6500\text{ Hz}$ to enhance vocal clarity and spatial detail.

---

## 6. Impulse Response (IR) Convolution

Linear, time-invariant (LTI) acoustic systems—such as rooms, cabinets, or high-end speaker enclosures—can be mathematically captured via an **Impulse Response** $h[n]$.

* **Discrete Convolution:**\
  Any input audio signal $x[n]$ can be passed through this acoustic profile via discrete convolution (typically accelerated via the Fast Fourier Transform, FFT, popularized by **Cooley and Tukey, 1965**):

  $$
  y[n] = (x * h)[n] = \sum_{k=-\infty}^{\infty} x[k] \, h[n - k]
  $$
* **Application in this project:**\
  The architecture supports optional IR convolution (`.irs` / `.wav` kernels) via `zita-convolver` / EasyEffects when custom room or hardware correction impulses are supplied by the user.

---

## 7. True-Peak Limiting & Oversampling

Even when all discrete digital samples remain below $0.0\text{ dBFS}$, reconstructing the continuous analog waveform inside a DAC can generate **inter-sample peaks** that exceed $0\text{ dBFS}$, causing clipping distortion.

* **ITU-R BS.1770-4 Standard:**\
  Recommends oversampling (typically $4\times$) to detect and control true-peak levels ($dBTP$).
* **Application in this project:**\
  The final `limiter#0` stage enforces a ceiling of $-0.3\text{ dB}$ with $4\times$ oversampling, a $5.0\text{ ms}$ lookahead buffer, and a $50\text{ ms}$ release, guaranteeing distortion-free output across arbitrary dynamic transients.

---

## Key References

1. **Fletcher, H., & Munson, W. A. (1933).** *Loudness, its definition, measurement and calculation.* Journal of the Acoustical Society of America, 5(2), 82–108.
2. **ISO 226:2003 / 2023.** *Acoustics — Normal equal-loudness-level contours.* International Organization for Standardization.
3. **Shannon, C. E. (1949).** *Communication in the Presence of Noise.* Proceedings of the IRE, 37(1), 10–21.
4. **Bauer, B. B. (1961).** *Stereophonic Earphones and Binaural Loudspeakers.* Journal of the Audio Engineering Society, 9(2), 148–151.
5. **Cooley, J. W., & Tukey, J. W. (1965).** *An algorithm for the machine calculation of complex Fourier series.* Mathematics of Computation, 19(90), 297–301.
6. **Linkwitz, S. H. (1976).** *Active Crossover Networks for Noncoincident Drivers.* Journal of the Audio Engineering Society, 24(1), 2–8.
7. **Bristow-Johnson, R.** *Cookbook formulae for audio EQ biquad filter coefficients.*
8. **ITU-R BS.1770-4 (2015).** *Algorithms to measure audio programme loudness and true-peak audio level.* International Telecommunication Union.