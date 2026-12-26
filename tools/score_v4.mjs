// Offline stereo score. Run node tools/score_v4.mjs from the project root.
// Each part wraps through the downbeat, including the room reflections.
import { spawnSync } from "node:child_process";

const rate = 44100;
const tau = 2 * Math.PI;
const sin = Math.sin;
const parts = {
  soundings: { beat: .84, roots: [38, 34, 41, 36, 38, 34, 36, 33], lead: [69, 76, 74, 65, 72, 69, 67, 64] },
  redshift:  { beat: .68, roots: [38, 38, 34, 36, 38, 41, 34, 33], lead: [69, 76, 74, 67, 69, 77, 74, 64] },
  parallax:  { beat: .96, roots: [38, 39, 34, 33, 38, 39, 36, 33], lead: [81, 88, 86, 82, 81, 79, 76, 73] },
  moorings:  { beat: .92, roots: [41, 36, 38, 34, 41, 36, 34, 41], lead: [69, 76, 74, 72, 69, 67, 65, 65] },
};

function render(name, {beat, roots, lead}) {
  const n = Math.round(beat * 4 * roots.length * rate);
  const left = new Float32Array(n), right = new Float32Array(n);
  const flight = name === "soundings", combat = name === "redshift";
  const glass = name === "parallax", home = name === "moorings";

  function note(voice, key, start, beats, gain, pan = 0) {
    const length = Math.round(beats * beat * rate);
    const offset = Math.round(start * beat * rate);
    const freq = 440 * 2 ** ((key - 69) / 12);
    const l = gain * Math.sqrt(.5 - .5 * pan), r = gain * Math.sqrt(.5 + .5 * pan);
    const phase = tau * (start * .137 + key * .053);
    for (let i = 0; i < length; i++) {
      const t = i / rate, u = i / length, p = tau * freq * t;
      let v;
      if (voice === "choir") {
        const swell = sin(Math.PI * u) ** 1.35;
        const drift = .13 * sin(phase + 4.2 * t) + .03 * sin(27 * t);
        v = swell * (.56 * sin(p + drift) + .35 * sin(.997 * p - phase) +
          .25 * sin(1.003 * p + phase) + .19 * sin(2 * p + drift) +
          .12 * sin(3.002 * p + phase) + .054 * sin(5 * p - drift));
      } else if (voice === "bow") {
        const bow = .12 * sin(t * 28 + phase) + .06 * sin(7.3 * t);
        const arc = (1 - Math.exp(-5 * t)) * (1 - u ** 2);
        v = arc * (.52 * sin(p + bow) + .34 * sin(p * .996 - bow) +
          .29 * sin(2 * p + bow) + .18 * sin(3.004 * p + 3 * bow) +
          .11 * sin(4.01 * p - phase) + .065 * sin(6.008 * p + 5 * bow) +
          .052 * sin(7 * p + 7 * bow) + .041 * sin(9.002 * p - 8 * bow));
      } else if (voice === "felt" || voice === "bell") {
        const bell = voice === "bell";
        const attack = 1 - Math.exp(-t * (bell ? 16 : 125));
        v = attack * Math.exp(-4.1 * u) * (1 - u) * (sin(p) + .41 * sin(1.0017 * p) +
          Math.exp(-2 * t) * (.47 * sin((bell ? 2.68 : 2.002) * p) +
          .28 * sin(3.012 * p) + .16 * sin((bell ? 5.41 : 4.022) * p)));
      } else {
        // A pitched membrane with a short descending transient.
        const x = p + (voice === "drum" ? 16 : 2) * (1 - Math.exp(-39 * t));
        v = (1 - Math.exp(-180 * t)) * Math.exp(-5 * u) * (1 - u) *
          (sin(x) + .44 * sin(2.004 * x) + .22 * sin(3.01 * x));
      }
      const j = (i + offset) % n;
      left[j] += l * v;
      right[j] += r * v;
    }
  }

  roots.forEach((root, i) => {
    const bar = i * 4;
    const third = [38, 33].includes(root) ? 3 : 4;
    note("choir", root - 12, bar, 6, .53);
    note("choir", root, bar, 5.6, .39, -.24);
    note("choir", root + 7, bar + .18, 6, .27, .39);
    note("choir", root + 12 + third, bar + .5, 5, .19, -.52);
    note("choir", lead[i] - 12, bar, 5, home ? .32 : .21, .22);
    if (!glass) {
      note("bow", root + 12, bar + .06, 4.7, combat ? .42 : .22, -.38);
      note("bow", lead[i] - 12, bar + .58, 4.2, home ? .32 : .24, .37);
      note("bow", root + 19, bar + 1.43, 3.1, .16, -.22);
    }
    if (!combat || i % 2 === 0) {
      note(glass ? "bell" : "felt", lead[i], bar + .32, 4.7, glass ? .19 : .38, -.26);
      note("felt", root + 19, bar + 1.83, 3.2, .21, .51);
    }
    if (home || flight) {
      note("felt", root + 12, bar, 3.7, .32, -.14);
      note("felt", lead[(i + 1) % 8] - 12, bar + 3, 3.5, .28, .34);
      note("felt", root + third + 24, bar + 1.01, 3.4, .16, .17);
      if (home) note("felt", root + third + 24, bar + 2.54, 3, .2, -.56);
    }
    if (combat) {
      note("bow", root + 7, bar + 1.5, 1.45, .26, .21);
      note("bow", root + 12, bar + 3, .94, .33, -.27);
      for (const step of [0, 1.5, 3]) {
        note("drum", 32, bar + step, 1.45, step === 0 ? .88 : .49);
        note("pluck", root + 12, bar + step, .83, .46, -.22);
      }
      for (const step of [0, .5, 1, 1.5, 2.5, 3, 3.5])
        note("pluck", root + (step % 1 ? 19 : 12), bar + step, .64, .25, .38);
    }
    if (glass) note("choir", lead[i] - 11, bar + 1.7, 5.6, .105, .72);
  });

  // Stereo early reflections and diffuse, damped tails with circular addressing.
  for (const [delay, level] of [[.061,.26],[.101,.25],[.207,.26],[.337,.24],[.501,.21],[.723,.18],[1.123,.14]]) {
    const a = left.slice(), b = right.slice();
    let x = 0, y = 0;
    const lag = Math.round(delay * rate);
    for (let i = -128; i < n; i++) {
      const j = (i + n - lag) % n;
      x += .25 * (b[j] - x);
      y += .25 * (a[(j + 639) % n] - y);
      if (i >= 0) {
        left[i] += level * x;
        right[i] += level * y;
      }
    }
  }
  const samples = new Float32Array(n * 2);
  let peak = 0;
  for (let i = 0; i < n; i++) {
    samples[2*i] = left[i];
    samples[2*i+1] = right[i];
    peak = Math.max(peak, Math.abs(left[i]), Math.abs(right[i]));
  }
  for (let i = 0; i < samples.length; i++) samples[i] *= .85 / peak;
  const result = spawnSync("ffmpeg", ["-v","error","-y","-f","f32le","-ar",String(rate),"-ac","2","-i","-",
    "-c:a","libvorbis","-q:a","5","assets/music/" + name + ".ogg"], {input: samples});
  if (result.status !== 0) throw result.error ?? new Error(result.stderr.toString());
  console.log(name, n / rate);
}
for (const [name, part] of Object.entries(parts)) render(name, part);
