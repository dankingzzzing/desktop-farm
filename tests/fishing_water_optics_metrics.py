"""Analyze actual on/off/off Godot frames. Requires Pillow and NumPy.
Mask is water-contact world footprint projected into the production eye camera,
not an artist-chosen bright-pixel crop; the bobber and rod line are excluded.
"""
from pathlib import Path
import sys, json
import numpy as np
from PIL import Image

def analyze(d):
    data=json.loads((d/"frames.json").read_text("utf-8"))
    result={}
    for key,m in data.items():
        def read(s):
            return np.asarray(Image.open(d/(key+"_"+s+".png")).convert("RGB"),dtype=np.float32)
        off=read("off"); on=read("on"); control=read("off_again")
        rows,cols=off.shape[:2]
        yy,xx=np.mgrid[:rows,:cols]
        corners=np.array(m["wet_samples"])
        # Homography from four surveyed corners of actual inclined water plane
        # to local world metres. Each projection includes perspective.
        half=m["square_half"];world=half*np.array([[-1,-1],[1,-1],[1,1],[-1,1]])
        A=[]; b=[]
        for (u,v),(x,z) in zip(corners,world):
            A.extend([[u,v,1,0,0,0,-u*x,-v*x],[0,0,0,u,v,1,-u*z,-v*z]]); b.extend([x,z])
        H=np.r_[np.linalg.solve(A,b),1].reshape(3,3)
        de=H[2,0]*xx+H[2,1]*yy+H[2,2]
        with np.errstate(divide="ignore",invalid="ignore"):
            x=(H[0,0]*xx+H[0,1]*yy+H[0,2])/de
            z=(H[1,0]*xx+H[1,1]*yy+H[1,2])/de
        r=np.hypot(x,z); bx,by=m["bobber"]; tx,ty=m["rod_tip"]
        t=np.clip(((xx-bx)*(tx-bx)+(yy-by)*(ty-by))/max(1,(tx-bx)**2+(ty-by)**2),0,1)
        exclude=(np.hypot(xx-bx,yy-by)<17)|(np.hypot(xx-(bx+(tx-bx)*t),yy-(by+(ty-by)*t))<5)
        zone=(r<m["radius"])&(r>.04)&~exclude
        outside=(r>m["radius"]*1.04)&(r<m["radius"]*1.42)&~exclude
        # Report perceptual luminance differences on decoded 8-bit display RGB.
        # This is not a physical photometer, nor a perceived-quality score.
        weights=np.array([.2126,.7152,.0722],np.float32)
        signal=(on-off)@weights
        noise=(control-off)@weights
        ds=signal[zone]; ns=noise[zone]
        bg=np.abs(signal[outside])
        info={"wet_mask_pixels":int(zone.sum()),"positive_over_2":int((ds>2).sum()),
              "negative_under_-2":int((ds< -2).sum()),
              "signed_range":[round(float(ds.min()),3),round(float(ds.max()),3)],
              "mad":round(float(abs(ds).mean()),4),
              "null_mad":round(float(abs(ns).mean()),4),
              "null_abs_max":round(float(abs(ns).max()),3),
              "outside_mad":round(float(bg.mean()),4),"outside_abs_max":round(float(bg.max()),3)}
        print(d.name,key,info);result[key]=info
    return result

if __name__=="__main__":
    for name in sys.argv[1:]:analyze(Path(name))