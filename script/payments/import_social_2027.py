"""Import the published 2027 MDDSZ schedule. Read cell values without following external links."""
from datetime import date, timedelta
from hashlib import sha256
from pathlib import Path
import json, re, sys
from xml.etree import ElementTree as ET
from zipfile import ZipFile

FILE = Path(__file__).resolve().parents[2] / 'public/payments/data.json'
URL = 'https://www.gov.si/assets/ministrstva/MDDSZ/Direktorat-za-socialne-zadeve-/Terminski_plan_2027.xlsx'
SHA = '1e72b3d9e75e222ddaaa27cfff89828ebbf0b971f10df2980e2b5c63f7cfdd53'
SOURCE = 'mddsz2027'
MONTHS = 'JANUAR FEBRUAR MAREC APRIL MAJ JUNIJ JULIJ AVGUST SEPTEMBER OKTOBER NOVEMBER DECEMBER'.split()
KEYS = {
    'DS, Zois STIP': 'stipendije', 'PRO, SD, REJ': 'starsevski-dodatek',
    'OD': 'otroski-dodatek', 'DVD, DNO': 'druzinski-dodatki',
    'KDČ, DPID, SN': 'starsevska-nadomestila', 'DPID ODČ': 'oskrbovalec',
    'DPID DR (poračun)': 'druzinski-pomocnik', 'KD': 'komunikacijski-dodatek',
    'Trajna DSP - OZP': 'zdravstveni-prispevek', 'DSP I.obdelava': 'socialna-pomoc-1',
    'VD': 'varstveni-dodatek', 'DSP II.obdelava': 'socialna-pomoc-2', 'ID': 'izvozne-dajatve',
    'V, VI': 'vinjete', 'DS - dodatna obdelava': 'stipendije', 'OD2': 'od2'
}
def read_cells(path):
    if sha256(path.read_bytes()).hexdigest() != SHA:
        raise ValueError('Review the changed official workbook before importing it.')
    with ZipFile(path) as z:
        shared=[''.join(t.itertext()) for t in ET.fromstring(z.read('xl/sharedStrings.xml'))]
        table=ET.fromstring(z.read('xl/worksheets/sheet1.xml'))
        cells={}
        for c in table.findall('.//{*}c'):
            value=c.findtext('{*}v')
            if value:
                cells[c.get('r')]=(shared[int(value)] if c.get('t')=='s' else value).strip()
    assert cells['D2']=='Izplačilo' and cells['C2'].startswith('Zaključek vnosa')
    return cells

def as_date(raw):
    if raw.isdigit():
        return date(1899,12,30)+timedelta(days=int(raw))
    match=re.fullmatch(r'(pon|tor|sre|čet|pet|sob|ned)\s*\.?\s*(\d+)\.(\d+)(?:\.(\d{4}))?\.?',raw)
    if not match: raise ValueError(raw)
    weekday,d,m,y=match.groups()
    result=date(int(y or 2027),int(m),int(d))
    assert 'pon tor sre čet pet sob ned'.split()[result.weekday()]==weekday,raw
    return result

def load(path):
    values=read_cells(path)
    rows=[]
    month=0
    for i in range(6,160):
        if values.get(f'A{i}'):
            assert MONTHS[month]==values[f'A{i}']
            month+=1
        code=values[f'B{i}']
        cutoff=as_date(values[f'C{i}'])
        payday=as_date(values[f'D{i}'])
        assert cutoff<payday and payday.weekday()<5
        group=KEYS[code]
        plan=f'2027-{month:02}'
        extra=code=='DS - dodatna obdelava'
        row={'id':group+('-dodatna' if extra else '')+'-'+plan,'category':group,
             'date':payday.isoformat(),'plan_month':plan,'source_id':SOURCE,
             'source_row':i,'code':code,'cutoff':cutoff.isoformat()}
        if extra:row['label']='Državne štipendije – dodatna obdelava'
        rows.append(row)
    assert len({row['id'] for row in rows})==154 and month==12
    assert rows[-1]['date']=='2028-01-03'
    doc=json.loads(FILE.read_text())
    doc['sources'][SOURCE]={'title':'GOV.SI – Terminski plan izplačil javnih transferjev za leto 2027',
        'url':URL,'checked_on':'2026-12-19','sha256':SHA,'sheet':'2027','range':'A6:D159'}
    doc['categories']['od2']={'label':'OD2 (oznaka v načrtu)','source_label':'OD2','source_id':SOURCE}
    doc['events']=[e for e in doc['events'] if e['source_id']!=SOURCE]+rows
    doc['events'].sort(key=lambda r:(r['date'],r['category'],r['id']))
    doc['checked_on']=doc['sources'][SOURCE]['checked_on']
    doc['plan_year']=2027
    doc['plan_years']={'zpiz':[2026], 'social':[2026,2027]}
    assert len({e['id'] for e in doc['events']})==len(doc['events'])==317
    assert sum(r['date'].startswith('2027-') for r in doc['events'])==154
    FILE.write_text(json.dumps(doc,ensure_ascii=False,indent=2)+'\n')
    print('Verified',len(rows),'payments and CSD processing dates across',month,'plan months.')
if __name__=='__main__':
    load(Path(sys.argv[1]))
