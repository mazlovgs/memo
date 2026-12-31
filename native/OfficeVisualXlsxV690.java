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
    /** One actual image anchored in a dedicated blank worksheet row. */
    public static final class InlinePicture {
        public final TospikDocumentV688.Media media;
        public final int row;
        public final double leftFraction,widthFraction;
        public InlinePicture(TospikDocumentV688.Media media,int row,double leftFraction,double widthFraction){
            if(media==null||row<0||!Double.isFinite(leftFraction+widthFraction)||leftFraction<0||widthFraction<=0||leftFraction+widthFraction>1.0001)throw new IllegalArgumentException("Invalid worksheet picture");
            this.media=media;this.row=row;this.leftFraction=leftFraction;this.widthFraction=widthFraction;
        }
    }
    private static void imageTypes(StringBuilder types){
        if(types.indexOf("Extension=\"png\"")<0)types.append("<Default Extension=\"png\" ContentType=\"image/png\"/>");
        if(types.indexOf("Extension=\"jpg\"")<0)types.append("<Default Extension=\"jpg\" ContentType=\"image/jpeg\"/>");
    }
    static double widthPixels(double width){return Math.max(8,Math.min(1790,width*7+5));}
    static void appendInline(ZipOutputStream z,int sheet,InlinePicture picture,double[] widths,double rowHeightPt,File dir,StringBuilder types)throws IOException{
        if(dir==null||widths.length==0||rowHeightPt<=0)throw new IOException("Invalid picture placement");
        File f=new File(dir,picture.media.localRef);
        if(!f.getCanonicalFile().toPath().startsWith(dir.getCanonicalFile().toPath())||!f.isFile()||f.length()<=0||f.length()>12L*1024*1024)throw new IOException("Invalid worksheet media");
        imageTypes(types);types.append(type("xl/drawings/drawing"+sheet+".xml","drawing+xml"));
        String ext=picture.media.localRef.toLowerCase(Locale.ROOT).endsWith(".png")?"png":"jpg",media="source"+sheet+"_1."+ext;
        double sheetW=Arrays.stream(widths).map(OfficeVisualXlsxV690::widthPixels).sum(),rowH=rowHeightPt*96/72;
        double aspect=picture.media.box.width/picture.media.box.height,regionW=sheetW*picture.widthFraction;
        double imageW=Math.min(regionW,rowH*aspect),imageH=imageW/aspect;
        double x=sheetW*picture.leftFraction+(regionW-imageW)/2,y=(rowH-imageH)/2;
        int col=0;while(col<widths.length-1&&x>=widthPixels(widths[col])){x-=widthPixels(widths[col]);col++;}
        long cx=Math.max(1,emu(imageW)),cy=Math.max(1,emu(imageH));
        String drawing="<xdr:wsDr xmlns:xdr=\""+D+"\" xmlns:a=\""+A+"\" xmlns:r=\""+R+"\"><xdr:oneCellAnchor><xdr:from><xdr:col>"+col+"</xdr:col><xdr:colOff>"+emu(x)+"</xdr:colOff><xdr:row>"+picture.row+"</xdr:row><xdr:rowOff>"+emu(y)+"</xdr:rowOff></xdr:from><xdr:ext cx=\""+cx+"\" cy=\""+cy+"\"/><xdr:pic><xdr:nvPicPr><xdr:cNvPr id=\"1\" name=\"Tospik picture 1\"/><xdr:cNvPicPr/></xdr:nvPicPr><xdr:blipFill><a:blip r:embed=\"rId1\"/><a:stretch><a:fillRect/></a:stretch></xdr:blipFill><xdr:spPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\""+cx+"\" cy=\""+cy+"\"/></a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom></xdr:spPr></xdr:pic><xdr:clientData/></xdr:oneCellAnchor></xdr:wsDr>";
        z.putNextEntry(new ZipEntry("xl/media/"+media));try(InputStream in=new FileInputStream(f)){byte[] b=new byte[16384];int n;while((n=in.read(b))!=-1)z.write(b,0,n);}z.closeEntry();
        put(z,"xl/drawings/drawing"+sheet+".xml",drawing);
        put(z,"xl/drawings/_rels/drawing"+sheet+".xml.rels",rels(rel("rId1","image","../media/"+media)));
        put(z,"xl/worksheets/_rels/sheet"+sheet+".xml.rels",rels(rel("rId1","drawing","../drawings/drawing"+sheet+".xml")));
        // Own-format marker: preview still reads actual OOXML anchors, not a
        // screenshot. This marker distinguishes editable pictures from references.
        put(z,"xl/tospikInline"+sheet+".xml","<inline version=\"1\"/>");
    }
    static void append(ZipOutputStream z,int base,List<TospikDocumentV688.Page> views,File dir,StringBuilder types,StringBuilder wb,StringBuilder rs)throws IOException{
        if(views.isEmpty())return;
        imageTypes(types);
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
