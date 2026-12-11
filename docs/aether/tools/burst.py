# usage: burst.py video t0 t1 fps cropx cropy cropw croph tilew cols outprefix
import sys, os, subprocess, glob, shutil
from PIL import Image, ImageDraw, ImageFont
v,t0,t1,fps,cx,cy,cw,ch,tw,cols,out = sys.argv[1],float(sys.argv[2]),float(sys.argv[3]),float(sys.argv[4]),*map(int,sys.argv[5:11]),sys.argv[11]
tmp = out+'_frames'; shutil.rmtree(tmp, ignore_errors=True); os.makedirs(tmp)
subprocess.run(['ffmpeg','-v','error','-ss',str(t0),'-i',v,'-t',str(t1-t0),'-vf',f'fps={fps},crop={cw}:{ch}:{cx}:{cy},scale={tw}:-2','-q:v','3',os.path.join(tmp,'%04d.jpg')],check=True)
files = sorted(glob.glob(os.path.join(tmp,'*.jpg')))
font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 18)
rows = 4; per = cols*rows
for si in range(0,len(files),per):
    ch_ = files[si:si+per]; im0 = Image.open(ch_[0]); fw, fh = im0.size
    sh = Image.new('RGB',(cols*(fw+3), rows*(fh+3)),(255,0,255))
    for i,f in enumerate(ch_):
        im = Image.open(f); d = ImageDraw.Draw(im); t = t0 + (si+i)/fps
        d.rectangle([0,0,92,22],fill=(0,0,0)); d.text((3,1),f"{t:7.3f}",fill=(255,255,0),font=font)
        sh.paste(im,((i%cols)*(fw+3),(i//cols)*(fh+3)))
    sh.save(f"{out}_{si//per:02d}.jpg",quality=88)
print(len(files),'frames', (len(files)+per-1)//per, 'sheets')
