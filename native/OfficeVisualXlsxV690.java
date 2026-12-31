import java.io.*;
import java.util.*;
import java.util.zip.*;
import java.nio.charset.StandardCharsets;
/** A separate, explicitly labelled source view, not a claim of editable
 * free-layout Excel. Original pixels and independent regions remain in XLSX
 * DrawingML; editable data worksheets remain unchanged. */
public final class OfficeVisualXlsxV690 {
    private OfficeVisualXlsxV690(){}
    private static final String S="http://schemas.openxmlformats.org/spreadsheetml/2006/main", R="http://schemas.openxmlformats.org/officeDocument/2006/relationships", PR="http://schemas.openxmlformats.org/package/2006/relationships", D="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing", A="http://schemas.openxmlformats.org/drawingml/2006/main";
    private static void put(ZipOutputStream z,String name,String value)throws IOException{z.putNextEntry(new ZipEntry(name));z.write(value.getBytes(StandardCharsets.UTF_8));z.closeEntry();}
    private static String rel(String id,String kind,String target){return "<Relationship Id=\""+id+"\" Type=\""+R+"/"+kind+"\" Target=\""+target+"\"/>";}
    private static String rels(String s){return "<Relationships xmlns=\""+PR+"\">"+s+"</Relationships>";}
    private static String type(String part,String mime){return "<Override PartName=\"/"+part+"\" ContentType=\"application/vnd.openxmlformats-officedocument."+mime+"\"/>";}
    private static long emu(double px){return Math.max(0,Math.round(px*9525));}
    static void append(ZipOutputStream z,int base,List<TospikDocumentV688.Page> views,File dir,StringBuilder types,StringBuilder wb,StringBuilder rs)throws IOException{
        if(views.isEmpty())return;
        types.append("<Default Extension=\"png\" ContentType=\"image/png\"/><Default Extension=\"jpg\" ContentType=\"image/jpeg\"/>");
        long total=0;
        for(int i=0;i<views.size();i++){
            var p=views.get(i);int k=base+i+1;String sheet="xl/worksheets/sheet"+k+".xml",draw="xl/drawings/drawing"+k+".xml";
            types.append(type(sheet,"spreadsheetml.worksheet+xml")).append(type(draw,"drawing+xml"));
            rs.append(rel("rId"+k,"worksheet","worksheets/sheet"+k+".xml"));wb.append("<sheet name=\"Kaynak ").append(i+1).append("\" sheetId=\"").append(k).append("\" r:id=\"rId").append(k).append("\"/>");
            put(z,sheet,"<worksheet xmlns=\""+S+"\" xmlns:r=\""+R+"\"><sheetPr><pageSetUpPr fitToPage=\"1\"/></sheetPr><sheetViews><sheetView workbookViewId=\"0\" showGridLines=\"0\"/></sheetViews><sheetData/><pageMargins left=\"0.2\" right=\"0.2\" top=\"0.2\" bottom=\"0.2\" header=\"0\" footer=\"0\"/><pageSetup paperSize=\"9\" fitToWidth=\"1\" fitToHeight=\"1\"/><drawing r:id=\"rId1\"/></worksheet>");
            put(z,"xl/worksheets/_rels/sheet"+k+".xml.rels",rels(rel("rId1","drawing","../drawings/drawing"+k+".xml")));
            StringBuilder d=new StringBuilder("<xdr:wsDr xmlns:xdr=\""+D+"\" xmlns:a=\""+A+"\" xmlns:r=\""+R+"\">"),dr=new StringBuilder();
            double scale=Math.min(1,1100.0/Math.max(p.width,p.height));int n=0;
            for(var m:p.media){
                File f=new File(dir,m.localRef);if(!f.getCanonicalFile().toPath().startsWith(dir.getCanonicalFile().toPath())||!f.isFile()||f.length()>12L*1024*1024)throw new IOException("Invalid media");
                total+=f.length();if(total>100L*1024*1024)throw new IOException("Reference media limit");
                String ext=m.localRef.endsWith(".png")?"png":"jpg", media="source"+k+"_"+(++n)+"."+ext,rid="rId"+n;
                z.putNextEntry(new ZipEntry("xl/media/"+media));try(InputStream in=new FileInputStream(f)){byte[] b=new byte[16384];int count;while((count=in.read(b))!=-1)z.write(b,0,count);}z.closeEntry();
                dr.append(rel(rid,"image","../media/"+media));
                long x=emu(m.box.x*scale),y=emu(m.box.y*scale),w=Math.max(1,emu(m.box.width*scale)),h=Math.max(1,emu(m.box.height*scale));
                d.append("<xdr:absoluteAnchor><xdr:pos x=\"").append(x).append("\" y=\"").append(y).append("\"/><xdr:ext cx=\"").append(w).append("\" cy=\"").append(h).append("\"/><xdr:pic><xdr:nvPicPr><xdr:cNvPr id=\"").append(n).append("\" name=\"Source ").append(n).append("\"/><xdr:cNvPicPr/></xdr:nvPicPr><xdr:blipFill><a:blip r:embed=\"").append(rid).append("\"/><a:stretch><a:fillRect/></a:stretch></xdr:blipFill><xdr:spPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\"").append(w).append("\" cy=\"").append(h).append("\"/></a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom></xdr:spPr></xdr:pic><xdr:clientData/></xdr:absoluteAnchor>");
            }
            put(z,draw,d.append("</xdr:wsDr>").toString());put(z,"xl/drawings/_rels/drawing"+k+".xml.rels",rels(dr.toString()));
            // The preview uses actual drawing coordinates, with only page extent
            // stored separately. No embedded document content in logs.
            put(z,"xl/tospikSource"+k+".xml","<source width=\""+p.width*scale+"\" height=\""+p.height*scale+"\"/>");
        }
    }
}
