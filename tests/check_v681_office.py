"""Open actual generated OOXML outputs with two independent readers."""
import sys
from pptx import Presentation
from docx import Document
from openpyxl import load_workbook
p=Presentation(sys.argv[1])
t=p.slides[0].shapes[0].table
assert len(t.rows)==5 and len(t.columns)==3
assert t.cell(0,0).text=="Product" and t.cell(4,2).text=="4.90"
d=Document(sys.argv[2])
t=d.tables[0]
assert len(t.rows)==5 and len(t.columns)==3
assert t.cell(0,0).text=="Product" and t.cell(4,2).text=="4.90"
book=load_workbook(sys.argv[3])
sheet=book.active
assert sheet.cell(1,1).value=="Product"
assert float(sheet.cell(5,3).value)==4.90
print("Actual XLSX, PPTX and DOCX opened as editable tables in independent readers")
