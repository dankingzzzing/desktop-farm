"""Contact prints only: unchanged native Godot frames fitted into labelled cells.
Use: python tests/j9_jade_contact_sheets.py <J8 route dir> <J9 route dir> <output dir>
Retains original WebPs and verifies the actual logged camera pose before pairing.
"""
from pathlib import Path
import re, sys, shutil
from PIL import Image, ImageDraw, ImageFont

old,new,out=map(Path,sys.argv[1:4])
out.mkdir(parents=True,exist_ok=True)
# Optional local-light retake of the exact same previously acquired, certified
# and freshly reloaded test stone. Reject even a small lens/transform mismatch.
relit=Path(sys.argv[4]) if len(sys.argv)>4 else None
relit_marks={"j9-06-polish","j9-arc-06-polish","j9-lit-profile","07-close-lit","07-close-daylight"}
def actual(run,m):
    if relit and run==new and m in relit_marks:
        if pose(relit,m)!=pose(new,m):raise RuntimeError("Relit camera not identical: "+m)
        return relit
    return run
font_path=Path("C:/Windows/Fonts/msyh.ttc")
def font(px):
    return ImageFont.truetype(str(font_path),px)
def load(run,mark):
    return Image.open(actual(run,mark)/"shots"/f"after-{mark}.webp").convert("RGB")
def pose(run,mark):
    s=(run/"engine.log").read_text(encoding="utf-8",errors="replace")
    return re.search(r"^K35_FRAME "+re.escape(mark)+r" size=(.+?)$",s,re.M).group(1).strip()
def sheet(rows,title,subtitle,name):
    tile_w,tile_h=688,430
    canvas=Image.new("RGB",(2*tile_w+30,len(rows)*(tile_h+44)+114),"#f4f0e4")
    d=ImageDraw.Draw(canvas);d.text((12,8),title,font=font(31),fill="#203e36");d.text((12,61),subtitle,font=font(18),fill="#486259")
    for j,row in enumerate(rows):
        for k,(run,m,label) in enumerate(row):
            im=load(run,m)
            if im.size!=(1280,800):raise RuntimeError(f"{m} is {im.size}, expected 1280×800")
            x=10+k*(tile_w+10);y=102+j*(tile_h+44)
            canvas.paste(im.resize((tile_w,tile_h),Image.Resampling.LANCZOS),(x,y))
            d.text((x+4,y+tile_h+4),label,font=font(20),fill="#33443a")
    canvas.save(out/name,quality=91,method=5)
pairs=[]
for m,label in (("01-intake","顾客看料"),("02-rind","原石近景"),("05-close-face","初次切开")):
    if pose(old,m)!=pose(new,m):
        print(f"NOT included as same-pose: {m}");continue
    pairs.append([(old,m,"J8 · "+label),(new,m,"J9 · "+label)])
if not pairs:raise ValueError("No matching camera pose")
sheet(pairs,"溪露翡翠｜冻结 J8 对照本次 J9","同一种子、同机位、同视场角与时间 · 左：旧样本 V3　右：新料 V4","jade-before-after.webp")
stages=[("01-intake","① 看料：交易前，第一人称原位"),("j9-two-retained","② 初切：同一刀的两块实件"),("j9-06-coarse","③ 粗磨：真实去料后移至观察工位"),("j9-06-fine","④ 精磨：再去料，保持相同的观察镜头"),("j9-06-polish","⑤ 抛光：同一切面的光泽与色根"),("08-reload","收藏后重载：同一原石和三件留样")]
sheet([[(new,m,k) for m,k in stages[i:i+2]] for i in range(0,6,2)],"同一块石的五个阶段与收藏","Godot 真实农场、实际输入、两次切割 · 近景观察镜头单独标注；没有使用静态渲染","jade-five-stages.webp")
for m,_ in stages:
    shutil.copy2(actual(new,m)/"shots"/("after-"+m+".webp"),out/(m+".webp"))
for m in ["j9-rough-profile","j9-rough-front","j9-lit-profile","07-close-lit","07-close-daylight","05b-second-cut","04-mid-feed"]:
    shutil.copy2(actual(new,m)/"shots"/("after-"+m+".webp"),out/(m+".webp"))

# Second lens is a small oblique move around the same real appraisal rest.
# Never crop or colour-correct these evidence frames or retouch their glare.
arcs=[("06-coarse","粗磨 · 短斜磨痕"),("06-fine","细磨 · 单向浅痕"),("06-polish","抛光 · 原工位灯反射")]
if all((new/"shots"/f"after-j9-arc-{m}.webp").is_file() for m,_ in arcs):
    sheet([[(new,"j9-"+m,label+" · 固定角度"),(new,"j9-arc-"+m,label+" · 移动角度")] for m,label in arcs],
        "同一块真实切件 · 加工与小弧度观察","每行同一实际处理阶段、同一光源，左右不同角度；三行各自保持同一镜头。","jade-finish-arc.webp")
    for m,_ in arcs:
        shutil.copy2(actual(new,"j9-arc-"+m)/"shots"/f"after-j9-arc-{m}.webp",out/f"j9-arc-{m}.webp")
