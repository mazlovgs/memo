"""Independent package + openpyxl check; not an Office visual render.
Run after V695RegressionTest <output-directory>."""
import sys, zipfile, json
from pathlib import Path
from xml.etree import ElementTree as ET
import openpyxl
root=Path(sys.argv[1])
def check(p):
    with zipfile.ZipFile(p) as z:
        assert z.testzip() is None
        media=[n for n in z.namelist() if n.startswith('xl/media/')]
        drawings=[n for n in z.namelist() if n.startswith('xl/drawings/drawing') and n.endswith('.xml')]
        anchors=[]
        for d in drawings:
            data=ET.fromstring(z.read(d))
            anchors.append([[(node.tag.rsplit('}',1)[-1],node.text) for node in a.iter() if node.tag.rsplit('}',1)[-1] in ('col','row','colOff','rowOff')] for a in data])
    wb=openpyxl.load_workbook(p)
    cells=[[(c.coordinate,c.value) for row in s for c in row if c.value not in (None,'')] for s in wb.worksheets]
    images=[len(s._images) for s in wb.worksheets]
    return dict(media=len(media),sheets=len(cells),text=cells,images=images,anchors=anchors)
one=check(root/'alkmene695.xlsx');multi=check(root/'alkmene695-multi.xlsx')
assert one['text'][0]==multi['text'][0]==multi['text'][1]
assert one['images']==[10] and multi['images']==[10,10]
assert one['anchors'][0]==multi['anchors'][0]==multi['anchors'][1]
print(json.dumps(dict(single_media=one['media'],multi_media=multi['media'],single_cells=len(one['text'][0]),single_images=one['images'],multi_images=multi['images'],anchor_positions_equal=True,cell_values_equal=True,rendered=False),indent=2))
