"""Render 2D plan from Godot trace (never substitutes for a native screenshot)."""
from pathlib import Path
import json,csv,math
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parents[1];docs=root/'docs'
j=json.loads((docs/'j8-scene-census.json').read_text(encoding='utf8'))
folder=docs/'screenshots'/'j8-global';folder.mkdir(exist_ok=True,parents=True)
def font(n):return ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',n)
def clean(t):return str(t).replace('_',' ')
im=Image.new('RGB',(1620,1130),'#f7f4e9');d=ImageDraw.Draw(im)
d.text((40,26),'J8.1  /  农场实测总平面',font=font(43),fill='#193b36')
d.text((43,93),'基线 7990cf1  ·  Godot 4.7.2 实际场景树  ·  成熟农场测试档 / 五级工坊  ·  单位：米',font=font(23),fill='#405d54')
def x(p):return (72+(p[0]+28)*15.1,190+(p[1]+32)*15.1)
d.rounded_rectangle((34,148,1074,1120),18,fill='#e3ebd7')
for n in range(-25,36,5):
 a,b=x((n,-32)),x((n,29))
 d.line((a,b),fill='#cfdbc5');d.text((a[0]-9,163),str(n),font=font(13),fill='#59745e')
for n in range(-30,31,5):
 a,b=x((-28,n)),x((37,n))
 d.line((a,b),fill='#cfdbc5');d.text((37,a[1]-8),str(n),font=font(13),fill='#59745e')
for row in j['roads']:
 d.line([x(p) for p in row['polyline']], fill='#c69b69',width=max(2,int(15.1*row['width'])),joint='curve')
for i,s in enumerate(j['sites'],1):
 if s['id']=='apiary':continue
 a,b,w,h=s['bounds']; p0=x((a,b));p1=x((a+w,b+h))
 d.rectangle([p0,p1],outline='#39615c' if i<=15 else '#754a2f',fill='#e4ba83' if i>15 else '#bbceac',width=2)
 if i>=16 and i<=24:continue
 cx,cy=x(s['center']);d.rounded_rectangle((cx-12,cy-11,cx+12,cy+11),5,fill='#2a524b')
 d.text((cx,cy),f'{i:02}',font=font(13),fill='white',anchor='mm')
d.text((1088,153),'位置索引 / 中心 X, Z',font=font(25),fill='#193b36')
names={'kitchen':'厨房','forge_workshop':'铸剑工坊','lapidary_workshop':'珠宝工坊','pickup_model':'运输皮卡','windmill':'风车塔基','lake_harbor':'湖港栈桥','apiary':'蜂场（未开放）','pet-cat':'猫窝','pet-dog':'狗窝','pet-duck':'鸭舍'}
for i,s in enumerate(j['sites'],1):
 if 16<=i<=24:continue
 y=204+(i-1 if i<16 else i-10)*31
 d.text((1095,y),f'{i:02}',font=font(18),fill='#946631')
 d.text((1145,y),names.get(s['id'],s['title']),font=font(18),fill='#26423a')
 c=s['center']
 d.text((1400,y),f'{c[0]:.2f}, {c[1]:.2f}' if c[0] is not None else '未实建',font=font(16),fill='#456153')
d.text((1092,1006),'棕色：建筑网格外包；绿框：场地保留区',font=font(17),fill='#456153')
d.text((1092,1040),'浅棕线：现有中心线及宽度；上方为 −Z',font=font(17),fill='#456153')
im.save(folder/'scene-layout.webp',quality=91)
with (docs/'j8-building-coordinates.tsv').open('w',encoding='utf-8-sig',newline='') as out:
 c=csv.writer(out,delimiter='\t');c.writerow(['编号','建筑/区块','名称','取样范围','中心X','中心Z','地面Y','旋转(度)','X最小','Z最小','X跨度','Z跨度','实际场景节点'])
 for i,s in enumerate(j['sites'],1):
  c.writerow([i,s['id'],names.get(s['id'],s['title']),s['type'],*s['center'],s['ground_y'],s['yaw'],*s['bounds'],s['node']])
