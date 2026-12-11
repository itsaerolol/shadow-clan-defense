import sys, numpy as np
from scipy.io import wavfile
from scipy.signal import stft
sr, x = wavfile.read(sys.argv[1]); x = x.astype(np.float32)/32768
hop = int(sr*0.02)
n = len(x)//hop
rms = np.array([np.sqrt(np.mean(x[i*hop:(i+1)*hop]**2)) for i in range(n)])
db = 20*np.log10(rms+1e-9)
print('duration', len(x)/sr, 'overall rms dB', 20*np.log10(np.sqrt(np.mean(x**2))+1e-9), 'peak', np.abs(x).max())
# per-second summary
for s in range(0, int(len(x)/sr), 1):
    seg = db[s*50:(s+1)*50]
    if len(seg): print(f"{s:3d}s  mean {seg.mean():6.1f}  max {seg.max():6.1f}")
# spectral flux onsets
f, t, Z = stft(x, sr, nperseg=1024, noverlap=1024-hop)
M = np.abs(Z)
flux = np.maximum(0, np.diff(M, axis=1)).sum(axis=0)
flux = (flux - np.median(flux)) / (np.std(flux)+1e-9)
thr = 3.0
on = [t[i+1] for i in range(1, len(flux)-1) if flux[i] > thr and flux[i] >= flux[i-1] and flux[i] >= flux[i+1]]
print('onsets', len(on), 'first 80:', ' '.join(f"{o:.2f}" for o in on[:80]))
np.save(sys.argv[2], np.array(on))
