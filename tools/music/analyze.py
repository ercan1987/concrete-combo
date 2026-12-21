"""Mix-Analyse: Terzband-Spektrum (mit Ziel-Kurve), Lautheitsverlauf, Spektrogramm als PNG."""
import sys, numpy as np, soundfile as sf
from scipy import signal
import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
def third_oct(x, sr):
    f, P = signal.welch(x, sr, nperseg=16384)
    cs = 1000 * 2 ** (np.arange(-17, 14) / 3)
    out = []
    for c in cs:
        m = (f >= c / 2 ** (1/6)) & (f < c * 2 ** (1/6))
        out.append(10 * np.log10(P[m].sum() + 1e-20))
    return cs, np.array(out)
paths = sys.argv[1:-1]; png = sys.argv[-1]
fig, ax = plt.subplots(len(paths), 3, figsize=(18, 3.2 * len(paths)), squeeze=False)
for k, p in enumerate(paths):
    x, sr = sf.read(p); m = x.mean(1) if x.ndim == 2 else x
    cs, b = third_oct(m, sr); b -= b[(cs > 900) & (cs < 1100)].mean()
    ax[k, 0].semilogx(cs, b, "o-"); ax[k, 0].semilogx(cs, -4.5 * np.log2(cs / 1000) * 0.8, "r--", alpha=.5)
    ax[k, 0].set_ylim(-35, 25); ax[k, 0].grid(True, which="both", alpha=.3); ax[k, 0].set_title(p.split("/")[-1] + " Terzbänder (rot ~ Referenzneigung)")
    w = int(sr * 0.4); rms = [20*np.log10(np.sqrt((m[i:i+w]**2).mean())+1e-9) for i in range(0, len(m)-w, w)]
    ax[k, 1].plot(np.arange(len(rms)) * 0.4, rms); ax[k, 1].set_title("RMS-Verlauf dB"); ax[k, 1].grid(alpha=.3)
    if x.ndim == 2:
        s = (x[:, 0] - x[:, 1]) / 2; mm = (x[:, 0] + x[:, 1]) / 2
        ax[k, 1].set_title("RMS dB | Seiten/Mitte %.1f dB" % (20*np.log10(np.sqrt((s**2).mean())/np.sqrt((mm**2).mean()))))
    f, t, S = signal.spectrogram(m[: sr * 40], sr, nperseg=2048, noverlap=1024)
    ax[k, 2].pcolormesh(t, f, 10*np.log10(S+1e-12), vmin=-110, vmax=-30, shading="auto"); ax[k, 2].set_yscale("symlog", linthresh=200); ax[k, 2].set_ylim(30, 20000)
plt.tight_layout(); plt.savefig(png, dpi=60)
