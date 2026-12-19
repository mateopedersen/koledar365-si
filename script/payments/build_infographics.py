#!/usr/bin/env python3
"""Exact SVG and WebP payment graphics drawn from the reviewed source JSON.

No dates are calculated from a last-business-day rule. Pillow only rasterizes
this newly authored diagram; the underlying data also drives the HTML table.
"""
import html
import json
from datetime import date
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parents[2]
DATA=json.loads((ROOT/'public/payments/data.json').read_text())
OUT=ROOT/'public/images/payments'
OUT.mkdir(parents=True,exist_ok=True)
WIDTH,HEIGHT=1440,900
BLUE,INK,MUTED,RED='#0054b8','#18314f','#647991','#c5253e'
MONTHS=['Januar','Februar','Marec','April','Maj','Junij','Julij','Avgust','September','Oktober','November','December']
DAYS=['ponedeljek','torek','sreda','četrtek','petek','sobota','nedelja']
font_dir=Path('/usr/share/fonts/truetype/dejavu')
FONT=font_dir/'DejaVuSans.ttf'
BOLD=font_dir/'DejaVuSans-Bold.ttf'
if not FONT.exists():
    font_dir=Path('/System/Library/Fonts/Supplemental')
    FONT=font_dir/'Arial.ttf'
    BOLD=font_dir/'Arial Bold.ttf'

class Drawing:
    def __init__(self,title):
        self.im=Image.new('RGB',(WIDTH,HEIGHT),'#f7f9fc');self.draw=ImageDraw.Draw(self.im)
        self.svg=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{WIDTH}" height="{HEIGHT}" viewBox="0 0 {WIDTH} {HEIGHT}" role="img"><title>{html.escape(title)}</title><rect width="1440" height="900" fill="#f7f9fc"/>']
    def rect(self,x,y,w,h,fill,r=0,stroke=None):
        self.draw.rounded_rectangle((x,y,x+w,y+h),radius=r,fill=fill,outline=stroke,width=2)
        self.svg.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"'+(f' stroke="{stroke}" stroke-width="2"' if stroke else '')+'/>')
    def text(self,x,y,value,size=18,fill=INK,bold=False,anchor='left'):
        font=ImageFont.truetype(str(BOLD if bold else FONT),size)
        self.draw.text((x,y),value,font=font,fill=fill,anchor={'left':'ls','center':'ms','right':'rs'}[anchor])
        self.svg.append(f'<text x="{x}" y="{y}" font-family="DejaVu Sans, sans-serif" font-size="{size}" font-weight="{700 if bold else 400}" fill="{fill}" text-anchor="'+{'left':'start','center':'middle','right':'end'}[anchor]+'">'+html.escape(value)+'</text>')
    def save(self,stem):
        self.svg.append('</svg>');(OUT/f'{stem}.svg').write_text('\n'.join(self.svg)+'\n')
        self.im.save(OUT/f'{stem}.webp','WEBP',quality=90,method=6)
        print(stem, (OUT/f'{stem}.webp').stat().st_size)

canvas=Drawing('Koledar izplačil pokojnin 2026 po uradnih datumih ZPIZ')
canvas.rect(0,0,WIDTH,212,'#12385e');canvas.rect(0,0,480,6,'#ffffff');canvas.rect(480,0,480,6,BLUE);canvas.rect(960,0,480,6,RED)
canvas.text(65,54,'KOLEDAR365 / OBJAVLJENI DATUMI',17,'#bed2e9',True)
canvas.text(65,123,'Izplačila pokojnin',49,'#ffffff',True)
canvas.text(65,165,'Redna mesečna izplačila v Sloveniji',20,'#d7e3f0')
canvas.text(1370,142,'2026',82,'#ffffff',True,'right')
events=sorted([event for event in DATA['events'] if event['source_id']=='zpiz'],key=lambda event:event['plan_month'])
assert len(events)==12
for index,event in enumerate(events):
    day=date.fromisoformat(event['date']);x=65+(index%4)*331;y=245+(index//4)*184
    special=day.month==12
    canvas.rect(x,y,310,162,'#fff3f5' if special else '#ffffff',12,'#e9bac3' if special else '#dce5ee')
    canvas.text(x+22,y+34,MONTHS[day.month-1].upper(),15,RED if special else MUTED,True)
    canvas.text(x+22,y+91,f'{day.day}. {day.month}. 2026',31,RED if special else BLUE,True)
    canvas.text(x+22,y+126,DAYS[day.weekday()],17,MUTED)
canvas.text(65,849,'Vir: ZPIZ · Podatki preverjeni 21. 10. 2026',17,MUTED)
canvas.text(1374,849,'koledar365.si/izplacila-pokojnin/',17,BLUE,True,'right')
canvas.save('pokojnine-2026')

canvas=Drawing('Izbrani socialni transferji: oktober, november in december 2026')
canvas.rect(0,0,480,6,'#ffffff');canvas.rect(480,0,480,6,BLUE);canvas.rect(960,0,480,6,RED)
canvas.text(65,57,'KOLEDAR365 / KOLEDAR CSD',17,BLUE,True)
canvas.text(65,126,'Izbrana izplačila ob koncu leta 2026',44,INK,True)
canvas.text(65,169,'Datumi nakazil po objavljenem terminskem planu. Brez internih rokov vnosa na CSD.',18,MUTED)
canvas.rect(65,213,1306,72,'#12385e',10)
canvas.text(90,258,'PREJEMEK',15,'#ffffff',True)
for i,month in enumerate((10,11,12)):
    canvas.text(691+i*269,258,MONTHS[month-1].upper(),17,'#ffffff',True,'center')
rows=[('otroski-dodatek',['Otroški dodatek']),('varstveni-dodatek',['Varstveni dodatek']),('socialna-pomoc-1',['Denarna socialna pomoč','I. obdelava']),('stipendije',['Državne in Zoisove','štipendije'])]
for i,(category,labels) in enumerate(rows):
    y=305+i*119;canvas.rect(65,y,1306,101,'#ffffff',8,'#dce5ee')
    for j,label in enumerate(labels):canvas.text(90,y+(49 if len(labels)==1 else 40)+j*27,label,21 if j==0 else 18,INK if j==0 else MUTED,j==0)
    for column,month in enumerate((10,11,12)):
        event=next(event for event in DATA['events'] if event['category']==category and event['plan_month']==f'2026-{month:02d}')
        day=date.fromisoformat(event['date']);assert day.month==month
        x=691+column*269;canvas.text(x,y+44,f'{day.day}. {day.month}.',30,BLUE,True,'center');canvas.text(x,y+73,DAYS[day.weekday()],15,MUTED,False,'center')
canvas.text(65,834,'Vir: CSD · Preverjeno 21. 10. 2026 · Prikazani so izbrani prejemki.',17,MUTED)
canvas.text(65,869,'Celoten pregled: koledar365.si/izplacila-socialnih-transferjev/',17,BLUE,True)
canvas.save('socialni-transferji-2026')


def status_graphic(title, subtitle, stem, cards, source):
    canvas = Drawing(title)
    canvas.rect(0, 0, WIDTH, 288, '#103457')
    for index, color in enumerate(('#ffffff', BLUE, RED)):
        canvas.rect(480*index, 0, 480, 8, color)
    canvas.text(66, 76, 'KOLEDAR365 / SLOVENIJA', 19, '#c4def4', True)
    canvas.text(66, 158, title, 50, '#ffffff', True)
    canvas.text(68, 222, subtitle, 24, '#d7e7f4')
    for index, (eyebrow, heading, lines) in enumerate(cards):
        x = 65 + 655*index
        canvas.rect(x, 338, 620, 398, '#ffffff', 24, '#cbdcea')
        canvas.rect(x+32, 374, 60, 7, RED if index else BLUE, 3)
        canvas.text(x+32, 426, eyebrow, 18, BLUE, True)
        canvas.text(x+32, 507, heading, 44, INK, True)
        for row, line in enumerate(lines):
            canvas.text(x+32, 576+36*row, line, 24, MUTED)
    canvas.text(65, 814, source, 18, MUTED)
    canvas.text(65, 858, 'Stanje objav: 11. 12. 2026', 18, BLUE, True)
    canvas.save(stem)


def social_schedule_2027():
    chart = Drawing('Socialni transferji 2027 – izbrana nakazila po mesecih izplačila')
    chart.rect(0,0,WIDTH,146,'#10375e')
    chart.rect(0,0,WIDTH,7,'#1874ed')
    chart.text(47,51,'KOLEDAR365   /   SLOVENIJA',17,'#bcdcff',True)
    chart.text(47,108,'Socialni transferji 2027',46,'#ffffff',True)
    chart.text(1390,97,'Mesec izplačila',23,'#dbedf4',True,'right')
    columns = [('stipendije','Štipendije'),('otroski-dodatek','Otroški dodatek'),
               ('socialna-pomoc-1','DSP I.'),('socialna-pomoc-2','DSP II.'),('varstveni-dodatek','Varstveni dodatek')]
    centers = [341,582,797,995,1246]
    chart.rect(34,165,1372,54,'#dceaf2',8)
    chart.text(59,199,'Mesec',19,INK,True)
    for (_,title),cx in zip(columns,centers):
        chart.text(cx,199,title,18,INK,True,'center')
    for month in range(1,13):
        y=222+(month-1)*46
        chart.rect(34,y,1372,45,'#ffffff' if month%2 else '#eef4f8')
        chart.text(59,y+30,MONTHS[month-1],20,INK,True)
        for (cat,_),cx in zip(columns,centers):
            days=[date.fromisoformat(e['date']).strftime('%-d.%-m.') for e in DATA['events']
                  if e['date'].startswith(f'2027-{month:02}-') and e['category']==cat]
            assert len(days)==(2 if cat=='stipendije' and month in (10,11) else 1), (month,cat,days)
            chart.text(cx,y+30,' / '.join(days),20,'#0054b8' if cat.startswith('socialna') else INK,True,'center')
    chart.text(45,813,'DSP = denarna socialna pomoč. Pri štipendijah sta oktobra in novembra dodana termina za državne štipendije.',17,MUTED)
    chart.text(45,853,'Vir: GOV.SI in CSD (prenos iz decembra 2026)',17,INK,True)
    chart.text(1392,853,'koledar365.si/izplacila-socialnih-transferjev/',17,BLUE,True,'right')
    chart.save('socialni-transferji-2027')


social_schedule_2027()

status_graphic(
    'Izplačila pokojnin 2027', 'Kako brati mesečni pregled rokov in objavljenih datumov',
    'pokojnine-2027', [
        ('REDNA MESEČNA NAKAZILA', 'Zadnji delovni dan', [
            'Zakonski rok za redna izplačila.', 'Okvirni pregled je v koledarju.']),
        ('URADNI RAZPORED ZPIZ', 'Čaka na objavo', [
            'Točen datum preverite pri ZPIZ.', 'Za prvo nakazilo velja tudi odločba.']),
    ], 'Vir: ZPIZ in ZPIZ-2, 111. člen.')
