import sys, numpy as np
from scipy.io import wavfile
from scipy.signal import stft
sr, x = wavfile.read(sys.argv[1]); x = x.astype(np.float32)/32768
hop = 220  # 10 ms
f, t, Z = stft(x, sr, nperseg=2048, noverlap=2048-hop)
M = np.abs(Z)
# tempo from low-band flux 30-120s
low = M[(f>40)&(f<200)]
flux = np.maximum(0, np.diff(low, axis=1)).sum(0)
seg = flux[int(30/0.01):int(120/0.01)]; seg = seg - seg.mean()
ac = np.correlate(seg, seg, 'full')[len(seg)-1:]
lags = np.arange(len(ac))*0.01
rng = (lags>0.3)&(lags<1.2)
best = lags[rng][np.argmax(ac[rng])]
print(f"beat period {best:.3f}s  -> {60/best:.1f} BPM")
# narrow tonal band near 6.8 kHz: find peak freq first
band = (f>6000)&(f<7600)
spec_mean = M[band].mean(1); fpk = f[band][np.argmax(spec_mean)]
print('peak tone in 6-7.6k', round(fpk))
b = M[(f>fpk-120)&(f<fpk+120)].mean(0)
ref = np.median(M[(f>5000)&(f<6000)], axis=0)+1e-9
ratio = b/ref
z = (ratio - np.median(ratio))/(np.std(ratio)+1e-9)
ev = [t[i] for i in range(1,len(z)-1) if z[i]>4 and z[i]>=z[i-1] and z[i]>=z[i+1]]
# merge within 30ms
m=[]
for e in ev:
    if not m or e-m[-1]>0.03: m.append(e)
print('tick events', len(m))
# group into bursts (gap > 0.35s)
bursts=[]; cur=[m[0]]
for e in m[1:]:
    if e-cur[-1] < 0.35: cur.append(e)
    else: bursts.append(cur); cur=[e]
bursts.append(cur)
for bb in bursts[:60]:
    iv = np.diff(bb).mean() if len(bb)>1 else 0
    print(f"burst {bb[0]:7.2f}-{bb[-1]:7.2f}  n={len(bb):3d}  mean interval {iv*1000:5.0f} ms")
