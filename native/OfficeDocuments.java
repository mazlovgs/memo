import java.io.*;
import java.util.*;
import java.util.zip.*;
import java.nio.charset.StandardCharsets;
import javax.xml.parsers.DocumentBuilderFactory;
import org.w3c.dom.*;

public final class OfficeDocuments {
    private static final String REL="http://schemas.openxmlformats.org/officeDocument/2006/relationships/";
    private static final String CT="http://schemas.openxmlformats.org/package/2006/content-types";
    private static final String PR="http://schemas.openxmlformats.org/package/2006/relationships";
    private static final String W="http://schemas.openxmlformats.org/wordprocessingml/2006/main";
    private static final String S="http://schemas.openxmlformats.org/spreadsheetml/2006/main";
    private static final String P="http://schemas.openxmlformats.org/presentationml/2006/main";
    private static final String A="http://schemas.openxmlformats.org/drawingml/2006/main";
    private static final String HEADER="<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>";
    private OfficeDocuments() {}
    public static String esc(String s) {
        StringBuilder b=new StringBuilder();
        s.codePoints().forEach(cp -> {if(cp==9||cp==10||cp==13||cp>=32 && cp<=0xd7ff||cp>=0xe000&&cp<=0xfffd||cp>=0x10000&&cp<=0x10ffff) {
            switch(cp) {case 38:b.append("&amp;");break;case 60:b.append("&lt;");break;case 62:b.append("&gt;");break;case 34:b.append("&quot;");break;case 39:b.append("&apos;");break;default:b.appendCodePoint(cp);}
        }});
        return b.toString();
    }
    private static void put(ZipOutputStream z,String name,String text)throws IOException {put(z,name,(HEADER+text).getBytes(StandardCharsets.UTF_8));}
    private static void put(ZipOutputStream z,String name,byte[] data)throws IOException {z.putNextEntry(new ZipEntry(name));z.write(data);z.closeEntry();}
    private static String defaults(){return "<Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/>";}
    private static String type(String part,String mime){return "<Override PartName=\"/"+part+"\" ContentType=\"application/vnd.openxmlformats-officedocument."+mime+"\"/>";}
    private static String rel(String id,String kind,String target){return "<Relationship Id=\""+id+"\" Type=\""+REL+kind+"\" Target=\""+target+"\"/>";}
    private static String rels(String body){return "<Relationships xmlns=\""+PR+"\">"+body+"</Relationships>";}
    private static void root(ZipOutputStream z,String part)throws IOException {put(z,"_rels/.rels",rels(rel("rId1","officeDocument",part)));}
    public static void docx(File file,String title,String body)throws IOException{
        try(ZipOutputStream z=new ZipOutputStream(new FileOutputStream(file))){
            put(z,"[Content_Types].xml","<Types xmlns=\""+CT+"\">"+defaults()+type("word/document.xml","wordprocessingml.document.main+xml")+"</Types>");
            root(z,"word/document.xml");
            StringBuilder d=new StringBuilder("<w:document xmlns:w=\""+W+"\"><w:body>");
            if(!title.trim().isEmpty()) d.append(paragraph(title,true));
            for(String line:body.split("\\r\\n|\\r|\\n",-1))d.append(paragraph(line,false));
            d.append("<w:sectPr><w:pgSz w:w=\"11906\" w:h=\"16838\"/><w:pgMar w:top=\"1440\" w:right=\"1440\" w:bottom=\"1440\" w:left=\"1440\"/></w:sectPr></w:body></w:document>");
            put(z,"word/document.xml",d.toString());
        }
    }
    public static final class PositionedText {
        public final String text,family;public final double x,y,w,h,size;public final boolean bold,italic;
        public PositionedText(String text,double x,double y,double w,double h,double size,String family,boolean bold,boolean italic){
            this.text=text;this.x=x;this.y=y;this.w=w;this.h=h;this.size=size;this.family=family;this.bold=bold;this.italic=italic;
        }
    }
    public static final class LayoutPage {
        public final double width,height;public final List<PositionedText> text;
        public final TableGridV674.Grid editableTable;
        public LayoutPage(double w,double h,List<PositionedText> text){this(w,h,text,null);}
        public LayoutPage(double w,double h,List<PositionedText> text,TableGridV674.Grid table){this.width=w;this.height=h;this.text=text;this.editableTable=table;}
    }
    private static boolean valid(PositionedText t,LayoutPage p){
        return t.text!=null&&!t.text.isEmpty()&&Double.isFinite(t.x)&&Double.isFinite(t.y)&&Double.isFinite(t.w)&&Double.isFinite(t.h)&&Double.isFinite(t.size)&&t.x>=0&&t.y>=0&&t.w>0&&t.h>0&&t.size>0&&t.x+t.w<=p.width+.1&&t.y+t.h<=p.height+.1;
    }
    private static long clamp(long n,long lo,long hi){return Math.max(lo,Math.min(hi,n));}
    private static String pptPositioned(LayoutPage p,long w,long h){
        if(p.width<=0||p.height<=0)return "";
        if(p.editableTable!=null){
            String table=pptTableV681(p,w,h);
            if(table!=null)return table;
        }
        double scale=Math.min(w/p.width,h/p.height);
        long ox=Math.round((w-p.width*scale)/2),oy=Math.round((h-p.height*scale)/2);
        StringBuilder shapes=new StringBuilder();int id=2;
        for(PositionedText t:p.text){
            if(!valid(t,p)||id>1201)continue;
            long x=clamp(ox+Math.round(t.x*scale),0,w-1),y=clamp(oy+Math.round(t.y*scale),0,h-1);
            long tw=clamp(Math.round((t.w+t.size*.3)*scale),1,w-x),th=clamp(Math.round(Math.max(t.h,t.size*1.25)*scale),1,h-y);
            long fs=clamp(Math.round(t.size*scale/12700.0*100),200,14400);
            shapes.append("<p:sp><p:nvSpPr><p:cNvPr id=\"").append(id++).append("\" name=\"Text\"/><p:cNvSpPr txBox=\"1\"/><p:nvPr/></p:nvSpPr><p:spPr><a:xfrm><a:off x=\"").append(x).append("\" y=\"").append(y).append("\"/><a:ext cx=\"").append(tw).append("\" cy=\"").append(th).append("\"/></a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom><a:noFill/><a:ln><a:noFill/></a:ln></p:spPr><p:txBody><a:bodyPr wrap=\"none\" lIns=\"0\" rIns=\"0\" tIns=\"0\" bIns=\"0\"/><a:lstStyle/><a:p><a:r><a:rPr sz=\"").append(fs).append("\" b=\"").append(t.bold?1:0).append("\" i=\"").append(t.italic?1:0).append("\"><a:latin typeface=\"").append(esc(t.family)).append("\"/></a:rPr><a:t>").append(esc(t.text)).append("</a:t></a:r></a:p></p:txBody></p:sp>");
        }
        return shapes.toString();
    }
    /** Native editable DrawingML table, not a screenshot or group of fake text cells. */
    private static String pptTableV681(LayoutPage p,long w,long h){
        TableGridV674.Grid g=p.editableTable;
        int nr=g.rows(),nc=g.cols();
        if(nr<2||nc<2||nr>100||nc>40||nr*nc>2500||g.sx<=0||g.sy<=0)return null;
        TableGridV674.Cell[][] owner=new TableGridV674.Cell[nr][nc];
        for(TableGridV674.Cell c:g.cells){
            if(c.row<0||c.col<0||c.rows<1||c.cols<1||c.row+c.rows>nr||c.col+c.cols>nc)return null;
            for(int r=c.row;r<c.row+c.rows;r++)for(int col=c.col;col<c.col+c.cols;col++){
                if(owner[r][col]!=null)return null;owner[r][col]=c;
            }
        }
        for(int r=0;r<nr;r++)for(int c=0;c<nc;c++)if(owner[r][c]==null)return null;
        double scale=Math.min(w/p.width,h/p.height);
        long ox=Math.round((w-p.width*scale)/2),oy=Math.round((h-p.height*scale)/2);
        long[] cols=new long[nc+1],rows=new long[nr+1];
        for(int c=0;c<=nc;c++)cols[c]=Math.round(g.x[c]*g.sx*scale);
        for(int r=0;r<=nr;r++)rows[r]=Math.round(g.y[r]*g.sy*scale);
        long x=ox+cols[0],y=oy+rows[0],tw=cols[nc]-cols[0],th=rows[nr]-rows[0];
        if(x<0||y<0||tw<1||th<1||x+tw>w+1||y+th>h+1)return null;
        StringBuilder a=new StringBuilder("<p:graphicFrame><p:nvGraphicFramePr><p:cNvPr id=\"2\" name=\"Editable table\"/><p:cNvGraphicFramePr/><p:nvPr/></p:nvGraphicFramePr><p:xfrm><a:off x=\"").append(x).append("\" y=\"").append(y).append("\"/><a:ext cx=\"").append(tw).append("\" cy=\"").append(th).append("\"/></p:xfrm><a:graphic><a:graphicData uri=\"http://schemas.openxmlformats.org/drawingml/2006/table\"><a:tbl><a:tblPr firstRow=\"0\" bandRow=\"0\"/><a:tblGrid>");
        for(int c=0;c<nc;c++){long cw=cols[c+1]-cols[c];if(cw<1)return null;a.append("<a:gridCol w=\"").append(cw).append("\"/>");}
        a.append("</a:tblGrid>");
        String[] edges={"lnL","lnR","lnT","lnB"};
        for(int r=0;r<nr;r++){
            long rh=rows[r+1]-rows[r];if(rh<1)return null;
            a.append("<a:tr h=\"").append(rh).append("\">");
            for(int c=0;c<nc;c++){
                TableGridV674.Cell cell=owner[r][c];boolean anchor=r==cell.row&&c==cell.col;
                a.append("<a:tc");
                if(c==cell.col&&cell.cols>1)a.append(" gridSpan=\"").append(cell.cols).append("\"");
                if(r==cell.row&&cell.rows>1)a.append(" rowSpan=\"").append(cell.rows).append("\"");
                if(c>cell.col)a.append(" hMerge=\"1\"");
                if(r>cell.row)a.append(" vMerge=\"1\"");
                a.append("><a:txBody><a:bodyPr/><a:lstStyle/>");
                String value=anchor?cell.text:"";long font=clamp(Math.round(cell.size*scale/12700.0*100),200,14400);
                String align="center".equals(cell.align)?"ctr":"right".equals(cell.align)?"r":"l";
                for(String line:value.split("\\n",-1)){
                    a.append("<a:p><a:pPr algn=\"").append(align).append("\"/><a:r><a:rPr sz=\"").append(font).append("\" b=\"").append(cell.bold?1:0).append("\" i=\"").append(cell.italic?1:0).append("\"><a:latin typeface=\"").append(esc(cell.family)).append("\"/></a:rPr><a:t>").append(esc(line)).append("</a:t></a:r></a:p>");
                }
                a.append("</a:txBody><a:tcPr marL=\"0\" marR=\"0\" marT=\"0\" marB=\"0\" anchor=\"ctr\">");
                for(int e=0;e<4;e++){
                    boolean outer=e==0?c==cell.col:e==1?c==cell.col+cell.cols-1:e==2?r==cell.row:r==cell.row+cell.rows-1;
                    a.append("<a:").append(edges[e]).append(" w=\"6350\">").append(outer&&(cell.borders&(1<<e))!=0?"<a:solidFill><a:srgbClr val=\"000000\"/></a:solidFill>":"<a:noFill/>").append("</a:").append(edges[e]).append(">");
                }
                a.append("<a:solidFill><a:srgbClr val=\"").append(cell.fill.matches("[0-9A-Fa-f]{6}")?cell.fill:"FFFFFF").append("\"/></a:solidFill></a:tcPr></a:tc>");
            }
            a.append("</a:tr>");
        }
        return a.append("</a:tbl></a:graphicData></a:graphic></p:graphicFrame>").toString();
    }
    // Streaming PDF -> Word packaging. Only the current page is produced in memory.
    // Keep the original image bounds and JPEG quality. A4 page geometry and
    // pageBreakBefore prevent oversized inline drawings from creating blank pages.
    @FunctionalInterface public interface PdfPageProducer {
        void produce(int index, PdfPageSink sink) throws Exception;
    }
    @FunctionalInterface public interface JpegProducer {
        void write(OutputStream output) throws IOException;
    }
    public static final class PdfPageSink {
        private final ZipOutputStream zip;
        private final Writer body, relationships;
        private final int page, count;
        private final boolean editable;
        private boolean written;
        private PdfPageSink(ZipOutputStream zip, Writer body, Writer relationships,
                int page, int count, boolean editable) {
            this.zip=zip;this.body=body;this.relationships=relationships;
            this.page=page;this.count=count;this.editable=editable;
        }
        private void requireUnused(boolean text) throws IOException {
            if(written||editable!=text)throw new IOException("Geçersiz Word sayfa çıktısı: "+page);
        }
        private void complete() throws IOException {
            if(editable&&page<count)body.write("<w:p><w:r><w:br w:type=\"page\"/></w:r></w:p>");
            written=true;
        }
        public void image(JpegProducer jpeg) throws IOException {
            image(6675120,9418320,jpeg);
        }
        public void image(int sourceWidth,int sourceHeight,JpegProducer jpeg) throws IOException {
            requireUnused(false);
            if(sourceWidth<=0||sourceHeight<=0)throw new IOException("Geçersiz PDF sayfa ölçüsü.");
            double scale=Math.min(6675120.0/sourceWidth,9418320.0/sourceHeight);
            long cx=Math.max(1,Math.round(sourceWidth*scale)),cy=Math.max(1,Math.round(sourceHeight*scale));
            String name="page_"+page+".jpg", id="rId"+(page+1);
            // JPEG is already compressed. Write directly to the package, not a byte list.
            zip.setLevel(Deflater.NO_COMPRESSION);
            zip.putNextEntry(new ZipEntry("word/media/"+name));
            jpeg.write(zip);
            zip.closeEntry();
            zip.setLevel(Deflater.DEFAULT_COMPRESSION);
            relationships.write(rel(id,"image","media/"+name));
            body.write("<w:p><w:pPr>"+(page>1?"<w:pageBreakBefore/>":"")
                +"<w:spacing w:before=\"0\" w:after=\"0\"/><w:jc w:val=\"center\"/></w:pPr><w:r><w:drawing><wp:inline distT=\"0\" distB=\"0\" distL=\"0\" distR=\"0\" xmlns:wp=\"http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing\">"
                +"<wp:extent cx=\""+cx+"\" cy=\""+cy+"\"/><wp:docPr id=\""+page+"\" name=\"Sayfa "+page+"\"/>"
                +"<a:graphic xmlns:a=\""+A+"\"><a:graphicData uri=\"http://schemas.openxmlformats.org/drawingml/2006/picture\"><pic:pic xmlns:pic=\"http://schemas.openxmlformats.org/drawingml/2006/picture\">"
                +"<pic:nvPicPr><pic:cNvPr id=\""+page+"\" name=\""+name+"\"/><pic:cNvPicPr/></pic:nvPicPr>"
                +"<pic:blipFill><a:blip r:embed=\""+id+"\" xmlns:r=\""+REL.substring(0,REL.length()-1)+"\"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>"
                +"<pic:spPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\""+cx+"\" cy=\""+cy+"\"/></a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom></pic:spPr>"
                +"</pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>");
            complete();
        }
        public void positioned(LayoutPage p) throws IOException {
            requireUnused(true);
            if(p.width<=0||p.height<=0)throw new IOException("Invalid PDF geometry");
            List<PositionedText> fragments=new ArrayList<>();
            for(PositionedText t:p.text)if(valid(t,p))fragments.add(t);
            fragments.sort(Comparator.comparingDouble(t->t.y));
            List<List<PositionedText>> rows=new ArrayList<>();
            for(PositionedText t:fragments){
                if(rows.isEmpty()||Math.abs(rows.get(rows.size()-1).get(0).y-t.y)>Math.max(2,t.size*.35))rows.add(new ArrayList<>());
                rows.get(rows.size()-1).add(t);
            }
            double scale=Math.min(10466.0/p.width,15398.0/p.height);double previous=0;
            if(rows.isEmpty())body.write("<w:p/>");
            for(List<PositionedText> line:rows){
                line.sort(Comparator.comparingDouble(t->t.x));
                PositionedText first=line.get(0);long left=clamp(Math.round(first.x*scale),0,10000);
                long before=clamp(Math.round((first.y-previous)*scale),0,3000);
                body.write("<w:p><w:pPr><w:tabs>");
                for(int i=1;i<line.size();i++){long x=clamp(Math.round(line.get(i).x*scale),0,10400);body.write("<w:tab w:val=\"left\" w:pos=\""+x+"\"/>");}
                body.write("</w:tabs><w:spacing w:before=\""+before+"\" w:after=\"0\"/><w:ind w:left=\""+left+"\"/></w:pPr>");
                for(int i=0;i<line.size();i++){
                    PositionedText t=line.get(i);long size=clamp(Math.round(t.size*scale/10),8,144);
                    if(i>0)body.write("<w:r><w:tab/></w:r>");
                    body.write("<w:r><w:rPr><w:rFonts w:ascii=\""+esc(t.family)+"\" w:hAnsi=\""+esc(t.family)+"\"/>"+(t.bold?"<w:b/>":"")+(t.italic?"<w:i/>":"")+"<w:sz w:val=\""+size+"\"/></w:rPr><w:t xml:space=\"preserve\">"+esc(t.text)+"</w:t></w:r>");
                }
                body.write("</w:p>");previous=line.stream().mapToDouble(t->t.y+Math.max(t.h,t.size*1.1)).max().orElse(first.y);
            }
            complete();
        }
        public void table674(TableGridV674.Grid g)throws IOException{
            requireUnused(true);
            double scale=Math.min(20,Math.min(10466.0/((g.x[g.cols()]-g.x[0])*g.sx),14500.0/((g.y[g.rows()]-g.y[0])*g.sy)));
            TableGridV674.Cell[][] matrix=new TableGridV674.Cell[g.rows()][g.cols()];
            for(TableGridV674.Cell c:g.cells)for(int r=c.row;r<c.row+c.rows;r++)for(int k=c.col;k<c.col+c.cols;k++)matrix[r][k]=c;
            body.write("<w:tbl><w:tblPr><w:tblW w:w=\"0\" w:type=\"auto\"/><w:tblBorders>");
            for(String edge:new String[]{"top","left","bottom","right","insideH","insideV"})body.write("<w:"+edge+" w:val=\"nil\"/>");
            body.write("</w:tblBorders><w:tblLayout w:type=\"fixed\"/><w:tblCellMar><w:top w:w=\"0\" w:type=\"dxa\"/><w:left w:w=\"0\" w:type=\"dxa\"/><w:bottom w:w=\"0\" w:type=\"dxa\"/><w:right w:w=\"0\" w:type=\"dxa\"/></w:tblCellMar></w:tblPr><w:tblGrid>");
            for(int c=0;c<g.cols();c++)body.write("<w:gridCol w:w=\""+Math.max(1,Math.round((g.x[c+1]-g.x[c])*g.sx*scale))+"\"/>");
            body.write("</w:tblGrid>");
            for(int r=0;r<g.rows();r++){
                body.write("<w:tr><w:trPr><w:trHeight w:val=\""+Math.max(1,Math.round((g.y[r+1]-g.y[r])*g.sy*scale))+"\" w:hRule=\"atLeast\"/></w:trPr>");
                for(int c=0;c<g.cols();){
                    TableGridV674.Cell cell=matrix[r][c];boolean first=cell.row==r;
                    long width=Math.max(1,Math.round((g.x[c+cell.cols]-g.x[c])*g.sx*scale));
                    body.write("<w:tc><w:tcPr><w:tcW w:w=\""+width+"\" w:type=\"dxa\"/>");
                    if(cell.cols>1)body.write("<w:gridSpan w:val=\""+cell.cols+"\"/>");
                    if(cell.rows>1)body.write(first?"<w:vMerge w:val=\"restart\"/>":"<w:vMerge/>");
                    body.write("<w:tcBorders>");
                    String[] edges={"left","right","top","bottom"};
                    for(int e=0;e<4;e++)body.write("<w:"+edges[e]+" w:val=\""+((cell.borders&(1<<e))!=0?"single\" w:sz=\"4\" w:color=\"666666":"nil")+"\"/>");
                    body.write("</w:tcBorders>");
                    body.write("<w:shd w:val=\"clear\" w:color=\"auto\" w:fill=\""+cell.fill+"\"/><w:vAlign w:val=\"center\"/></w:tcPr>");
                    String v=first?cell.text:"";
                    for(String line:v.split("\\n",-1)){
                        body.write("<w:p><w:pPr><w:spacing w:before=\"0\" w:after=\"0\"/><w:jc w:val=\""+cell.align+"\"/></w:pPr><w:r><w:rPr><w:rFonts w:ascii=\""+esc(cell.family)+"\" w:hAnsi=\""+esc(cell.family)+"\"/>"+(cell.bold?"<w:b/>":"")+(cell.italic?"<w:i/>":"")+"<w:sz w:val=\""+clamp(Math.round(cell.size*scale/10),8,144)+"\"/></w:rPr><w:t xml:space=\"preserve\">"+esc(line)+"</w:t></w:r></w:p>");
                    }
                    body.write("</w:tc>");c+=cell.cols;
                }
                body.write("</w:tr>");
            }
            body.write("</w:tbl>");complete();
        }
        public void text(List<String> lines) throws IOException {
            requireUnused(true);
            if(lines.isEmpty())body.write("<w:p/>");
            for(String line:lines)body.write("<w:p><w:r><w:t xml:space=\"preserve\">"+esc(line)+"</w:t></w:r></w:p>");
            complete();
        }
    }
    private static void copyPart(ZipOutputStream zip,String name,File file)throws IOException{
        zip.putNextEntry(new ZipEntry(name));
        try(InputStream in=new BufferedInputStream(new FileInputStream(file))){
            byte[] buffer=new byte[65536];int n;
            while((n=in.read(buffer))!=-1)zip.write(buffer,0,n);
        }
        zip.closeEntry();
    }
    public static void writePdfDocx(File output,int pageCount,boolean editable,
            PdfPageProducer producer)throws Exception {
        if(pageCount<=0)throw new IOException("PDF içinde sayfa bulunamadı.");
        File parent=output.getAbsoluteFile().getParentFile();
        if(!parent.isDirectory()&&!parent.mkdirs())throw new IOException("Word klasörü oluşturulamadı.");
        if(output.exists())throw new IOException("Çıktı dosyası zaten var.");
        File partial=null,doc=null,links=null;
        try {
            partial=File.createTempFile("docx_",".part",parent);
            doc=File.createTempFile("docx_",".xml",parent);
            links=File.createTempFile("docx_rels_",".xml",parent);
            try(ZipOutputStream zip=new ZipOutputStream(new BufferedOutputStream(new FileOutputStream(partial)))){
                try(Writer body=new BufferedWriter(new OutputStreamWriter(new FileOutputStream(doc),StandardCharsets.UTF_8));
                    Writer relWriter=new BufferedWriter(new OutputStreamWriter(new FileOutputStream(links),StandardCharsets.UTF_8))){
                    body.write(HEADER+"<w:document xmlns:w=\""+W+"\"><w:body>");
                    relWriter.write(HEADER+"<Relationships xmlns=\""+PR+"\">");
                    for(int i=0;i<pageCount;i++){
                        PdfPageSink sink=new PdfPageSink(zip,body,relWriter,i+1,pageCount,editable);
                        producer.produce(i,sink);
                        if(!sink.written)throw new IOException("Word sayfası eksik: "+(i+1));
                    }
                    if(!editable)body.write("<w:sectPr><w:pgSz w:w=\"11906\" w:h=\"16838\"/><w:pgMar w:top=\"480\" w:right=\"480\" w:bottom=\"480\" w:left=\"480\" w:header=\"0\" w:footer=\"0\" w:gutter=\"0\"/></w:sectPr>");
                    else body.write("<w:sectPr><w:pgSz w:w=\"11906\" w:h=\"16838\"/><w:pgMar w:top=\"720\" w:right=\"720\" w:bottom=\"720\" w:left=\"720\"/></w:sectPr>");
                    body.write("</w:body></w:document>");
                    relWriter.write("</Relationships>");
                }
                put(zip,"[Content_Types].xml","<Types xmlns=\""+CT+"\">"+defaults()
                    +(editable?"":"<Default Extension=\"jpg\" ContentType=\"image/jpeg\"/>")
                    +type("word/document.xml","wordprocessingml.document.main+xml")+"</Types>");
                root(zip,"word/document.xml");
                copyPart(zip,"word/document.xml",doc);
                copyPart(zip,"word/_rels/document.xml.rels",links);
            }
            if(!partial.renameTo(output))throw new IOException("Word dosyası tamamlanamadı.");
        } finally {
            if(partial!=null&&partial.exists())partial.delete();
            if(doc!=null)doc.delete();
            if(links!=null)links.delete();
        }
    }

    private static String paragraph(String text,boolean title){
        StringBuilder b=new StringBuilder("<w:p><w:r><w:rPr><w:rFonts w:ascii=\"Arial\" w:hAnsi=\"Arial\"/>");
        if(title)b.append("<w:b/><w:sz w:val=\"36\"/>");else b.append("<w:sz w:val=\"24\"/>");
        b.append("</w:rPr>");
        String[] parts=text.split("\\t",-1);
        for(int i=0;i<parts.length;i++){if(i>0)b.append("<w:tab/>");b.append("<w:t xml:space=\"preserve\">").append(esc(parts[i])).append("</w:t>");}
        return b.append("</w:r></w:p>").toString();
    }
    public static String col(int c){StringBuilder b=new StringBuilder();for(c++;c>0;c=(c-1)/26)b.insert(0,(char)('A'+(c-1)%26));return b.toString();}
    public static void xlsx(File file,List<List<List<String>>> sheets)throws IOException{
        xlsx(file,sheets,false);
    }
    // Preserve leading zeros, long IDs, localized decimals and all ambiguous strings.
    private static boolean safeNumericCell(String value){
        return value.matches("-?(0|[1-9][0-9]{0,14})(\\.[0-9]+)?") && value.replaceAll("[^0-9]","").length()<=15;
    }
    public static void xlsx(File file,List<List<List<String>>> sheets,boolean numericCells)throws IOException{
        if(sheets.isEmpty())throw new IOException("Sayfa yok.");
        try(ZipOutputStream z=new ZipOutputStream(new FileOutputStream(file))){
            StringBuilder types=new StringBuilder(defaults()).append(type("xl/workbook.xml","spreadsheetml.sheet.main+xml"));
            StringBuilder rs=new StringBuilder(), wb=new StringBuilder("<workbook xmlns=\""+S+"\" xmlns:r=\""+REL.substring(0,REL.length()-1)+"\"><sheets>");
            root(z,"xl/workbook.xml");
            for(int i=0;i<sheets.size();i++){
                int k=i+1;String name="xl/worksheets/sheet"+k+".xml";
                types.append(type(name,"spreadsheetml.worksheet+xml"));
                rs.append(rel("rId"+k,"worksheet","worksheets/sheet"+k+".xml"));
                wb.append("<sheet name=\"Sayfa ").append(k).append("\" sheetId=\"").append(k).append("\" r:id=\"rId").append(k).append("\"/>");
                StringBuilder sh=new StringBuilder("<worksheet xmlns=\""+S+"\">");
                int maxCols=0;
                for(List<String> row:sheets.get(i)){maxCols=Math.max(maxCols,row.size());if(maxCols>16384)throw new IOException("Çalışma sayfası sınırı aşıldı.");}
                int[] widths=new int[maxCols];
                for(List<String> row:sheets.get(i))for(int c=0;c<row.size();c++)widths[c]=Math.max(widths[c],Math.min(56,row.get(c).length()+3));
                if(maxCols>0){sh.append("<cols>");for(int c=0;c<maxCols;c++)sh.append("<col min=\"").append(c+1).append("\" max=\"").append(c+1).append("\" width=\"").append(Math.max(10,widths[c])).append("\" customWidth=\"1\"/>");sh.append("</cols>");}
                sh.append("<sheetData>");
                int r=0;
                for(List<String> row:sheets.get(i)){
                    if(++r>1048576||row.size()>16384)throw new IOException("Çalışma sayfası sınırı aşıldı.");
                    sh.append("<row r=\"").append(r).append("\">");
                    for(int c=0;c<row.size();c++) {
                        String value=row.get(c);
                        if(value.length()>32767)throw new IOException("Hücre metni çok uzun.");
                        if(numericCells && safeNumericCell(value))sh.append("<c r=\"").append(col(c)).append(r).append("\" t=\"n\"><v>").append(value).append("</v></c>");
                        else sh.append("<c r=\"").append(col(c)).append(r).append("\" t=\"inlineStr\"><is><t xml:space=\"preserve\">").append(esc(value)).append("</t></is></c>");
                    }
                    sh.append("</row>");
                }
                put(z,name,sh.append("</sheetData></worksheet>").toString());
            }
            put(z,"[Content_Types].xml","<Types xmlns=\""+CT+"\">"+types+"</Types>");
            put(z,"xl/workbook.xml",wb.append("</sheets></workbook>").toString());
            put(z,"xl/_rels/workbook.xml.rels",rels(rs.toString()));
        }
    }
    /** Native spreadsheet cells, measured row/column geometry and detected merged ranges.
     * Each page remains a separate sheet unless explicitly requested otherwise. */
    public static void xlsxLayout(File file,List<TableGridV674.Grid> grids,
            List<List<List<String>>> fallback,boolean numeric,boolean singleSheet)throws IOException{
        xlsxLayout(file,grids,fallback,numeric,singleSheet,Collections.emptyList(),null);
    }
    public static void xlsxLayout(File file,List<TableGridV674.Grid> grids,List<List<List<String>>> fallback,boolean numeric,boolean singleSheet,List<TospikDocumentV688.Page> views,File mediaDir)throws IOException{
        xlsxLayout(file,grids,fallback,numeric,singleSheet,views,mediaDir,Collections.emptyList());
    }
    public static void xlsxLayout(File file,List<TableGridV674.Grid> grids,List<List<List<String>>> fallback,boolean numeric,boolean singleSheet,List<TospikDocumentV688.Page> views,File mediaDir,List<OfficeVisualXlsxV690.InlinePicture> inline)throws IOException{
        if(grids.size()!=fallback.size()||grids.isEmpty()||(!inline.isEmpty()&&(inline.size()!=grids.size()||singleSheet&&inline.stream().anyMatch(Objects::nonNull))))throw new IOException("Invalid worksheet pages");
        Map<String,Integer> styles=new LinkedHashMap<>();
        List<TableGridV674.Cell> styleCells=new ArrayList<>();
        for(TableGridV674.Grid g:grids)if(g!=null)for(TableGridV674.Cell c:g.cells){
            String key=gridStyleKey(c);
            if(!styles.containsKey(key)){styles.put(key,styles.size()+1);styleCells.add(c);}
        }
        try(ZipOutputStream z=new ZipOutputStream(new FileOutputStream(file))){
            StringBuilder types=new StringBuilder(defaults()).append(type("xl/workbook.xml","spreadsheetml.sheet.main+xml")).append(type("xl/styles.xml","spreadsheetml.styles+xml"));
            StringBuilder rs=new StringBuilder(rel("rIdStyles","styles","styles.xml"));
            StringBuilder wb=new StringBuilder("<workbook xmlns=\""+S+"\" xmlns:r=\""+REL.substring(0,REL.length()-1)+"\"><sheets>");
            root(z,"xl/workbook.xml");
            int count=singleSheet?1:grids.size();StringBuilder printAreas=new StringBuilder();
            for(int i=0;i<count;i++){
                int k=i+1,start=singleSheet?0:i,end=singleSheet?grids.size():i+1,offset=0;
                String name="xl/worksheets/sheet"+k+".xml";
                types.append(type(name,"spreadsheetml.worksheet+xml"));
                rs.append(rel("rId"+k,"worksheet","worksheets/sheet"+k+".xml"));
                var sheetGrid=!singleSheet?grids.get(i):null;
                String sheetName=sheetGrid!=null&&sheetGrid.detailForm?"Form "+sheetGrid.detailOfPage:"Sayfa "+k;
                wb.append("<sheet name=\"").append(esc(sheetName)).append("\" sheetId=\"").append(k).append("\" r:id=\"rId").append(k).append("\"/>");
                double[] widths=new double[0];StringBuilder data=new StringBuilder(),merges=new StringBuilder();int mergeCount=0;
                OfficeVisualXlsxV690.InlinePicture picture=!singleSheet&&!inline.isEmpty()?inline.get(i):null;
                boolean pageFit=!singleSheet&&grids.get(i)!=null&&grids.get(i).pageLayout;List<Double> pictureRowHeights=new ArrayList<>();
                for(int n=start;n<end;n++){
                    TableGridV674.Grid g=grids.get(n);
                    if(g==null){
                        for(List<String> row:fallback.get(n)){
                            if(row.size()>16384)throw new IOException("Too many columns");
                            if(widths.length<row.size())widths=Arrays.copyOf(widths,row.size());
                            data.append("<row r=\"").append(++offset).append("\">");
                            for(int c=0;c<row.size();c++){
                                String v=row.get(c);widths[c]=Math.max(widths[c],Math.max(10,Math.min(56,v.length()+3)));
                                appendCell674(data,col(c)+offset,v,0,numeric);
                            }
                            data.append("</row>");
                        }
                    }else{
                        if(widths.length<g.cols())widths=Arrays.copyOf(widths,g.cols());
                        for(int c=0;c<g.cols();c++)widths[c]=Math.max(widths[c],Math.max(g.physicalFormV697?.15:.5,Math.min(255,((g.x[c+1]-g.x[c])*g.sx*96/72-(g.physicalFormV697?0:5))/(g.physicalFormV697?8:7))));
                        TableGridV674.Cell[][] matrix=new TableGridV674.Cell[g.rows()][g.cols()];
                        for(TableGridV674.Cell c:g.cells){
                            for(int a=c.row;a<c.row+c.rows;a++)for(int b=c.col;b<c.col+c.cols;b++)matrix[a][b]=c;
                            if(c.rows>1||c.cols>1){
                                merges.append("<mergeCell ref=\"").append(col(c.col)).append(offset+c.row+1).append(":").append(col(c.col+c.cols-1)).append(offset+c.row+c.rows).append("\"/>");mergeCount++;
                            }
                        }
                        for(int r=0;r<g.rows();r++){
                            int index=offset+r+1;
                            double rowHeight=(g.y[r+1]-g.y[r])*g.sy;
                            for(int c=0;c<g.cols();c++){var cell=matrix[r][c];if(cell.row!=r||cell.col!=c||cell.text.isEmpty())continue;
                                double usable=(g.x[c+cell.cols]-g.x[c])*g.sx-4;
                                int lines=0;for(String line:cell.text.split("\\R",-1))lines+=Math.max(1,(int)Math.ceil(line.codePointCount(0,line.length())*cell.size*.52/Math.max(1,usable)));
                                if(!g.physicalFormV697&&!g.naturalForm&&(picture==null||picture.editableWords<0))rowHeight=Math.max(rowHeight,(lines*cell.size*1.22+3)/cell.rows);
                            }
                            rowHeight=Math.max(g.physicalFormV697||g.naturalForm?0.75:2,Math.min(409,rowHeight));
                            if(picture!=null){
                                pictureRowHeights.add(rowHeight);
                                List<OfficeVisualXlsxV690.InlinePicture> allPictures=new ArrayList<>(picture.additional);allPictures.add(picture);
                                for(var pic:allPictures)if(r>=pic.row&&r<pic.endRow)for(int c=0;c<g.cols();c++){
                                    double left=(double)g.x[c]/g.x[g.cols()],right=(double)g.x[c+1]/g.x[g.cols()];
                                    if(!matrix[r][c].text.isEmpty()&&left<pic.leftFraction+pic.widthFraction-1e-6&&right>pic.leftFraction+1e-6)throw new IOException("Picture overlaps text cell");
                                }
                            }
                            data.append("<row r=\"").append(index).append("\" ht=\"").append(rowHeight).append("\" customHeight=\"1\">");
                            for(int c=0;c<g.cols();c++){
                                TableGridV674.Cell cell=matrix[r][c];
                                // A physical form keeps its measured widths/heights, but
                                // white unstyled empty cells need not consume XML/editor limits.
                                if(g.physicalFormV697&&cell.text.isEmpty()&&cell.rows==1&&cell.cols==1&&cell.borders==0&&"FFFFFF".equals(cell.fill))continue;
                                int style=styles.get(gridStyleKey(cell));
                                // Only the top-left cell carries value; covered cells retain border/fill.
                                appendCell674(data,col(c)+index,cell.row==r&&cell.col==c?cell.text:"",style,numeric);
                            }
                            data.append("</row>");
                        }
                        offset+=g.rows();
                    }
                    if(n+1<end)offset++;
                    if(offset>1048576)throw new IOException("Too many rows");
                }
                StringBuilder sh=new StringBuilder("<worksheet xmlns=\""+S+"\" xmlns:r=\""+REL.substring(0,REL.length()-1)+"\">");
                if(pageFit)sh.append("<sheetPr><pageSetUpPr fitToPage=\"1\"/></sheetPr>");
                sh.append("<sheetViews><sheetView workbookViewId=\"0\" showGridLines=\"0\"/></sheetViews>");
                if(widths.length>0){
                    sh.append("<cols>");
                    for(int c=0;c<widths.length;c++)sh.append("<col min=\"").append(c+1).append("\" max=\"").append(c+1).append("\" width=\"").append(Math.max(!singleSheet&&grids.get(i)!=null&&grids.get(i).physicalFormV697?.15:.5,widths[c])).append("\" customWidth=\"1\"/>");
                    sh.append("</cols>");
                }
                sh.append("<sheetData>").append(data).append("</sheetData>");
                if(mergeCount>0)sh.append("<mergeCells count=\"").append(mergeCount).append("\">").append(merges).append("</mergeCells>");
                if(pageFit){
                    sh.append("<pageMargins left=\"0.2\" right=\"0.2\" top=\"0.2\" bottom=\"0.2\" header=\"0\" footer=\"0\"/><pageSetup paperSize=\"9\" fitToWidth=\"1\" fitToHeight=\"1\"/>");
                    if(widths.length>0&&offset>0)printAreas.append("<definedName name=\"_xlnm.Print_Area\" localSheetId=\"").append(i).append("\">'").append(esc(sheetName)).append("'!$A$1:$").append(col(widths.length-1)).append('$').append(offset).append("</definedName>");
                }
                if(picture!=null){OfficeVisualXlsxV690.appendInline(z,k,picture,widths,pictureRowHeights,grids.get(i).x,mediaDir,types);sh.append("<drawing r:id=\"rId1\"/>");}
                if(sheetGrid!=null&&sheetGrid.naturalForm){
                    if(picture!=null)throw new IOException("Conflicting natural form drawing");
                    if(!sheetGrid.rules.isEmpty()){
                        OfficeVisualXlsxV690.appendFormRules(z,k,sheetGrid,types);sh.append("<drawing r:id=\"rId1\"/>");
                        put(z,"xl/tospikNatural"+k+".xml","<natural version=\"1\"/>");
                    }else put(z,"xl/tospikNatural"+k+".xml","<natural version=\"2\"/>");
                }
                if(sheetGrid!=null&&sheetGrid.detailForm)put(z,"xl/tospikDetail"+k+".xml","<detail page=\""+sheetGrid.detailOfPage+"\"/>");
                if(!singleSheet&&grids.get(i)!=null&&grids.get(i).physicalFormV697)put(z,"xl/tospikForm"+k+".xml",FormFieldsV698.marker(grids.get(i)));
                put(z,name,sh.append("</worksheet>").toString());
            }
            OfficeVisualXlsxV690.append(z,count,views,mediaDir,types,wb,rs);
            put(z,"xl/styles.xml",gridStyles674(styleCells));
            put(z,"[Content_Types].xml","<Types xmlns=\""+CT+"\">"+types+"</Types>");
            wb.append("</sheets>");if(printAreas.length()>0)wb.append("<definedNames>").append(printAreas).append("</definedNames>");
            put(z,"xl/workbook.xml",wb.append("</workbook>").toString());
            put(z,"xl/_rels/workbook.xml.rels",rels(rs.toString()));
        }
    }
    private static String gridStyleKey(TableGridV674.Cell c){
        return c.family+"|"+Math.round(c.size*2)+"|"+c.bold+"|"+c.italic+"|"+c.fill+"|"+c.color+"|"+c.align+"|"+c.borders+"|"+c.wrap+"|"+c.indent+"|"+c.rowGuideV7196;
    }
    private static void appendCell674(StringBuilder b,String ref,String value,int style,boolean numeric)throws IOException{
        if(value.length()>32767)throw new IOException("Cell too long");
        b.append("<c r=\"").append(ref).append("\" s=\"").append(style).append("\"");
        if(numeric&&safeNumericCell(value))b.append(" t=\"n\"><v>").append(value).append("</v></c>");
        else b.append(" t=\"inlineStr\"><is><t xml:space=\"preserve\">").append(esc(value)).append("</t></is></c>");
    }
    private static String gridStyles674(List<TableGridV674.Cell> cells){
        StringBuilder fonts=new StringBuilder("<font><sz val=\"11\"/><name val=\"Arial\"/></font>");
        StringBuilder fills=new StringBuilder("<fill><patternFill patternType=\"none\"/></fill><fill><patternFill patternType=\"gray125\"/></fill>");
        StringBuilder xf=new StringBuilder("<xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\"/>");
        int i=0;
        for(TableGridV674.Cell c:cells){
            fonts.append("<font>").append(c.bold?"<b/>":"").append(c.italic?"<i/>":"").append("<sz val=\"").append(Math.round(c.size*2)/2.0).append("\"/><name val=\"").append(esc(c.family)).append("\"/><color rgb=\"FF").append(c.color.matches("[0-9A-Fa-f]{6}")?c.color:"000000").append("\"/></font>");
            fills.append("<fill><patternFill patternType=\"solid\"><fgColor rgb=\"FF").append(c.fill).append("\"/><bgColor indexed=\"64\"/></patternFill></fill>");
            xf.append("<xf numFmtId=\"0\" fontId=\"").append(i+1).append("\" fillId=\"").append(i+2).append("\" borderId=\"").append(c.rowGuideV7196&&c.borders==0?16:c.borders&15).append("\" xfId=\"0\" applyFont=\"1\" applyFill=\"1\" applyBorder=\"1\" applyAlignment=\"1\"><alignment horizontal=\"").append(c.align).append("\" vertical=\"center\" wrapText=\"").append(c.wrap?1:0).append("\" indent=\"").append(Math.max(0,Math.min(30,c.indent))).append("\"/></xf>");
            i++;
        }
        StringBuilder borders=new StringBuilder("<borders count=\"17\">");
        for(int mask=0;mask<16;mask++){
            borders.append("<border>");String[] edges={"left","right","top","bottom"};
            for(int e=0;e<4;e++)borders.append("<").append(edges[e]).append((mask&(1<<e))!=0?" style=\"thin\"":"").append("/>");
            borders.append("<diagonal/></border>");
        }
        borders.append("<border><left/><right/><top/><bottom style=\"thin\"><color rgb=\"FFDADADA\"/></bottom><diagonal/></border></borders>");
        return "<styleSheet xmlns=\""+S+"\"><fonts count=\""+(i+1)+"\">"+fonts+"</fonts><fills count=\""+(i+2)+"\">"+fills+"</fills>"+borders+"<cellStyleXfs count=\"1\"><xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\"/></cellStyleXfs><cellXfs count=\""+(i+1)+"\">"+xf+"</cellXfs><cellStyles count=\"1\"><cellStyle name=\"Normal\" xfId=\"0\" builtinId=\"0\"/></cellStyles></styleSheet>";
    }
    private static String spTree(String shapes){return "<p:spTree><p:nvGrpSpPr><p:cNvPr id=\"1\" name=\"\"/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\"0\" cy=\"0\"/><a:chOff x=\"0\" y=\"0\"/><a:chExt cx=\"0\" cy=\"0\"/></a:xfrm></p:grpSpPr>"+shapes+"</p:spTree>";}
    private static String pns(){return " xmlns:p=\""+P+"\" xmlns:a=\""+A+"\" xmlns:r=\""+REL.substring(0,REL.length()-1)+"\"";}
    public static void pptx(File file,List<File> images,List<int[]> sizes)throws IOException{
        pptxInternal(file,images,sizes,null,null,false,null,null);
    }
    public static void pptx(File file,List<File> images,List<int[]> sizes,boolean wide)throws IOException{pptxInternal(file,images,sizes,null,null,wide,null,null);}
    public static void pptxText(File file,List<String> pages,boolean wide)throws IOException{pptxInternal(file,null,null,pages,null,wide,null,null);}
    public static void pptxPositioned(File file,List<LayoutPage> pages,boolean wide)throws IOException{pptxInternal(file,null,null,null,pages,wide,null,null);}
    /** Camera presentation: use shared page-space content guard results.
     * Each editable text and retained media region is a real slide object. */
    public static void pptxRichV703(File file,List<TospikDocumentV688.Page> pages,File mediaDir)throws IOException{
        if(pages==null||pages.isEmpty()||pages.size()>50||mediaDir==null||!mediaDir.isDirectory())throw new IOException("Presentation input limit");
        long texts=0,bytes=0;
        File root=mediaDir.getCanonicalFile();
        for(var p:pages){
            if(p.rotation!=0||p.text.size()>1200||(texts+=p.text.size())>16000||p.text.isEmpty()&&p.media.isEmpty())throw new IOException("Presentation content limit");
            for(var m:p.media){File f=new File(root,m.localRef).getCanonicalFile();if(!f.toPath().startsWith(root.toPath())||!f.isFile()||f.length()<1||f.length()>12L*1024*1024||(bytes+=f.length())>100L*1024*1024)throw new IOException("Presentation media limit");}
        }
        if(texts==0)throw new IOException("No safely editable slide text");
        try{pptxInternal(file,null,null,null,null,false,pages,root);}catch(IOException|RuntimeException e){file.delete();throw e;}
    }
    /** PDF appearance export: image-only slides are intentional, not failed OCR.
     * PNG is already losslessly encoded. Exact first-page aspect for a deck (PPTX has one slide size). */
    public static void pptxPreserved(File file,List<TospikDocumentV688.Page> pages,File mediaDir)throws IOException{
        if(pages==null||pages.isEmpty()||pages.size()>50||mediaDir==null||!mediaDir.isDirectory())throw new IOException("Presentation input limit");
        long total=0;File root=mediaDir.getCanonicalFile();
        for(var p:pages){if(!p.text.isEmpty()||p.media.size()!=1||!p.shapes.isEmpty())throw new IOException("Invalid preserved slide");var m=p.media.get(0);File f=new File(root,m.localRef).getCanonicalFile();
            if(!f.toPath().startsWith(root.toPath())||!f.isFile()||f.length()<1||f.length()>12L*1024*1024||(total+=f.length())>100L*1024*1024)throw new IOException("Presentation media limit");}
        try{pptxInternal(file,null,null,null,null,false,pages,root,true);}catch(IOException|RuntimeException e){file.delete();throw e;}
    }
    private static String pptRichTransformV703(TospikDocumentV688.Box box,double scale,long ox,long oy,long w,long h,double extraW,double minH){
        long x=clamp(ox+Math.round(box.x*scale),0,w-1),y=clamp(oy+Math.round(box.y*scale),0,h-1);
        long tw=clamp(Math.round((box.width+extraW)*scale),1,w-x),th=clamp(Math.round(Math.max(box.height,minH)*scale),1,h-y);
        return "<a:xfrm><a:off x=\""+x+"\" y=\""+y+"\"/><a:ext cx=\""+tw+"\" cy=\""+th+"\"/></a:xfrm>";
    }
    private static String pptRichV703(ZipOutputStream z,TospikDocumentV688.Page p,File mediaDir,int slide,long w,long h,StringBuilder links)throws IOException{
        double scale=Math.min(w/p.width,h/p.height);long ox=Math.round((w-p.width*scale)/2),oy=Math.round((h-p.height*scale)/2);
        StringBuilder shapes=new StringBuilder();int id=2,mediaIndex=0;
        // Pictures first, then editable text. ContentGuard already removed the
        // recognized glyphs only from retained visual regions.
        for(var m:p.media){
            File f=new File(mediaDir,m.localRef);String ext=m.localRef.toLowerCase(Locale.ROOT).endsWith(".png")?"png":"jpg";
            String name="slide"+slide+"_image"+(++mediaIndex)+"."+ext,rid="rId"+(mediaIndex+1);
            put(z,"ppt/media/"+name,readFile(f));links.append(rel(rid,"image","../media/"+name));
            shapes.append("<p:pic><p:nvPicPr><p:cNvPr id=\"").append(id++).append("\" name=\"Picture ").append(mediaIndex).append("\"/><p:cNvPicPr><a:picLocks noChangeAspect=\"1\"/></p:cNvPicPr><p:nvPr/></p:nvPicPr><p:blipFill><a:blip r:embed=\"").append(rid).append("\"/><a:stretch><a:fillRect/></a:stretch></p:blipFill><p:spPr>").append(pptRichTransformV703(m.box,scale,ox,oy,w,h,0,0)).append("<a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom></p:spPr></p:pic>");
        }
        for(var t:p.text){
            double margin=t.size*.25;for(var other:p.text)if(other!=t&&other.box.x>=t.box.x+t.box.width&&Math.abs(other.box.y-t.box.y)<Math.max(t.box.height,other.box.height)*.8)margin=Math.min(margin,Math.max(0,other.box.x-t.box.x-t.box.width));
            long fs=clamp(Math.round(t.size*scale/12700.0*100),200,14400);
            String align="center".equals(t.alignment)?"ctr":"right".equals(t.alignment)?"r":"l";
            shapes.append("<p:sp><p:nvSpPr><p:cNvPr id=\"").append(id++).append("\" name=\"Text\"/><p:cNvSpPr txBox=\"1\"/><p:nvPr/></p:nvSpPr><p:spPr>").append(pptRichTransformV703(t.box,scale,ox,oy,w,h,margin,t.size*1.25)).append("<a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom><a:noFill/><a:ln><a:noFill/></a:ln></p:spPr><p:txBody><a:bodyPr wrap=\"none\" lIns=\"0\" rIns=\"0\" tIns=\"0\" bIns=\"0\"/><a:lstStyle/><a:p><a:pPr algn=\"").append(align).append("\"/><a:r><a:rPr sz=\"").append(fs).append("\" b=\"").append(t.bold?1:0).append("\" i=\"").append(t.italic?1:0).append("\" u=\"").append(t.underline?"sng":"none").append("\"><a:solidFill><a:srgbClr val=\"").append(t.color).append("\"/></a:solidFill><a:latin typeface=\"").append(esc(t.font==null?"Arial":t.font)).append("\"/></a:rPr><a:t>").append(esc(t.value)).append("</a:t></a:r></a:p></p:txBody></p:sp>");
        }
        return shapes.toString();
    }
    private static void pptxInternal(File file,List<File> images,List<int[]> sizes,List<String> pages,List<LayoutPage> positioned,boolean wide,List<TospikDocumentV688.Page> rich,File mediaDir)throws IOException{pptxInternal(file,images,sizes,pages,positioned,wide,rich,mediaDir,false);}
    private static void pptxInternal(File file,List<File> images,List<int[]> sizes,List<String> pages,List<LayoutPage> positioned,boolean wide,List<TospikDocumentV688.Page> rich,File mediaDir,boolean exactAspect)throws IOException{
        int count=rich!=null?rich.size():positioned!=null?positioned.size():pages!=null?pages.size():images.size();
        if(count==0||(rich==null&&positioned==null&&pages==null&&sizes.size()!=count))throw new IOException("Slayt yok.");
        long w=wide?12192000L:9144000L,h=6858000L; // existing slide canvas
        if(rich!=null){double aspect=rich.get(0).width/rich.get(0).height;if(exactAspect){if(aspect<1){h=9144000L;w=Math.max(914400L,Math.round(h*aspect));}else{w=9144000L;h=Math.max(914400L,Math.round(w/aspect));}}else if(aspect<1){w=6858000L;h=9144000L;}else if(aspect>=1.55){w=12192000L;}}
        try(ZipOutputStream z=new ZipOutputStream(new FileOutputStream(file))){
            StringBuilder types=new StringBuilder(defaults()).append("<Default Extension=\"jpg\" ContentType=\"image/jpeg\"/>")
              .append(type("ppt/presentation.xml","presentationml.presentation.main+xml")).append(type("ppt/slideMasters/slideMaster1.xml","presentationml.slideMaster+xml")).append(type("ppt/slideLayouts/slideLayout1.xml","presentationml.slideLayout+xml")).append(type("ppt/theme/theme1.xml","theme+xml"));
            if(rich!=null){types.append("<Default Extension=\"png\" ContentType=\"image/png\"/>");put(z,"ppt/tospikRich703.xml","<tospikPresentation version=\"703\"/>");}
            root(z,"ppt/presentation.xml");
            StringBuilder list=new StringBuilder(), links=new StringBuilder(rel("rId1","slideMaster","slideMasters/slideMaster1.xml"));
            for(int i=0;i<count;i++){
                int k=i+1;String path="ppt/slides/slide"+k+".xml";
                types.append(type(path,"presentationml.slide+xml"));
                list.append("<p:sldId id=\"").append(255+k).append("\" r:id=\"rId").append(k+1).append("\"/>");
                links.append(rel("rId"+(k+1),"slide","slides/slide"+k+".xml"));
                if(rich!=null){
                    StringBuilder slideLinks=new StringBuilder(rel("rId1","slideLayout","../slideLayouts/slideLayout1.xml"));
                    String shapes=pptRichV703(z,rich.get(i),mediaDir,k,w,h,slideLinks);
                    put(z,path,"<p:sld"+pns()+"><p:cSld>"+spTree(shapes)+"</p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>");
                    put(z,"ppt/slides/_rels/slide"+k+".xml.rels",rels(slideLinks.toString()));
                    continue;
                }
                if(positioned!=null){
                    put(z,path,"<p:sld"+pns()+"><p:cSld>"+spTree(pptPositioned(positioned.get(i),w,h))+"</p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>");
                    put(z,"ppt/slides/_rels/slide"+k+".xml.rels",rels(rel("rId1","slideLayout","../slideLayouts/slideLayout1.xml")));
                    continue;
                }
                if(pages!=null){
                    StringBuilder body=new StringBuilder();
                    for(String line:pages.get(i).split("\\R",-1))body.append("<a:p><a:r><a:rPr lang=\"tr-TR\" sz=\"1800\"/><a:t>").append(esc(line)).append("</a:t></a:r></a:p>");
                    String shape="<p:sp><p:nvSpPr><p:cNvPr id=\"2\" name=\"Metin\"/><p:cNvSpPr txBox=\"1\"/><p:nvPr/></p:nvSpPr><p:spPr><a:xfrm><a:off x=\"400000\" y=\"400000\"/><a:ext cx=\""+(w-800000)+"\" cy=\""+(h-800000)+"\"/></a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom><a:noFill/></p:spPr><p:txBody><a:bodyPr wrap=\"square\"><a:normAutofit/></a:bodyPr><a:lstStyle/>"+body+"</p:txBody></p:sp>";
                    put(z,path,"<p:sld"+pns()+"><p:cSld>"+spTree(shape)+"</p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>");
                    put(z,"ppt/slides/_rels/slide"+k+".xml.rels",rels(rel("rId1","slideLayout","../slideLayouts/slideLayout1.xml")));
                    continue;
                }
                int[] dim=sizes.get(i);double scale=Math.min((double)w/dim[0],(double)h/dim[1]);
                long iw=Math.round(dim[0]*scale),ih=Math.round(dim[1]*scale);
                String pic="<p:pic><p:nvPicPr><p:cNvPr id=\"2\" name=\"Sayfa "+k+"\"/><p:cNvPicPr><a:picLocks noChangeAspect=\"1\"/></p:cNvPicPr><p:nvPr/></p:nvPicPr><p:blipFill><a:blip r:embed=\"rId2\"/><a:stretch><a:fillRect/></a:stretch></p:blipFill><p:spPr><a:xfrm><a:off x=\""+((w-iw)/2)+"\" y=\""+((h-ih)/2)+"\"/><a:ext cx=\""+iw+"\" cy=\""+ih+"\"/></a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom></p:spPr></p:pic>";
                put(z,path,"<p:sld"+pns()+"><p:cSld>"+spTree(pic)+"</p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>");
                put(z,"ppt/slides/_rels/slide"+k+".xml.rels",rels(rel("rId1","slideLayout","../slideLayouts/slideLayout1.xml")+rel("rId2","image","../media/image"+k+".jpg")));
                put(z,"ppt/media/image"+k+".jpg",readFile(images.get(i)));
            }
            put(z,"[Content_Types].xml","<Types xmlns=\""+CT+"\">"+types+"</Types>");
            put(z,"ppt/presentation.xml","<p:presentation"+pns()+"><p:sldMasterIdLst><p:sldMasterId id=\"2147483648\" r:id=\"rId1\"/></p:sldMasterIdLst><p:sldIdLst>"+list+"</p:sldIdLst><p:sldSz cx=\""+w+"\" cy=\""+h+"\"/><p:notesSz cx=\"6858000\" cy=\"9144000\"/></p:presentation>");
            put(z,"ppt/_rels/presentation.xml.rels",rels(links.toString()));
            put(z,"ppt/slideMasters/slideMaster1.xml","<p:sldMaster"+pns()+"><p:cSld>"+spTree("")+"</p:cSld><p:clrMap accent1=\"accent1\" accent2=\"accent2\" accent3=\"accent3\" accent4=\"accent4\" accent5=\"accent5\" accent6=\"accent6\" bg1=\"lt1\" bg2=\"lt2\" folHlink=\"folHlink\" hlink=\"hlink\" tx1=\"dk1\" tx2=\"dk2\"/><p:sldLayoutIdLst><p:sldLayoutId id=\"2147483649\" r:id=\"rId1\"/></p:sldLayoutIdLst><p:txStyles/></p:sldMaster>");
            put(z,"ppt/slideMasters/_rels/slideMaster1.xml.rels",rels(rel("rId1","slideLayout","../slideLayouts/slideLayout1.xml")+rel("rId2","theme","../theme/theme1.xml")));
            put(z,"ppt/slideLayouts/slideLayout1.xml","<p:sldLayout"+pns()+" type=\"blank\" preserve=\"1\"><p:cSld name=\"Blank\">"+spTree("")+"</p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>");
            put(z,"ppt/slideLayouts/_rels/slideLayout1.xml.rels",rels(rel("rId1","slideMaster","../slideMasters/slideMaster1.xml")));
            put(z,"ppt/theme/theme1.xml",theme());
        }
    }
    private static byte[] readFile(File f)throws IOException{try(InputStream in=new FileInputStream(f)){return read(in,32*1024*1024);}}
    private static byte[] read(InputStream in,int max)throws IOException{ByteArrayOutputStream o=new ByteArrayOutputStream();byte[] b=new byte[8192];int n;while((n=in.read(b))!=-1){if(o.size()+n>max)throw new IOException("Dosya giriş sınırı aşıldı.");o.write(b,0,n);}return o.toByteArray();}
    private static String theme(){
        String[] names={"dk1","lt1","dk2","lt2","accent1","accent2","accent3","accent4","accent5","accent6","hlink","folHlink"};
        String[] colors={"000000","FFFFFF","24324A","F1F4F7","4472C4","C55A11","70AD47","FFC000","5B9BD5","7030A0","0563C1","954F72"};
        StringBuilder cl=new StringBuilder();for(int i=0;i<names.length;i++)cl.append("<a:").append(names[i]).append("><a:srgbClr val=\"").append(colors[i]).append("\"/></a:").append(names[i]).append(">");
        String font="<a:latin typeface=\"Arial\"/><a:ea typeface=\"\"/><a:cs typeface=\"\"/>";
        String fill="<a:solidFill><a:schemeClr val=\"phClr\"/></a:solidFill>";
        return "<a:theme xmlns:a=\""+A+"\" name=\"Tospik\"><a:themeElements><a:clrScheme name=\"Tospik\">"+cl+"</a:clrScheme><a:fontScheme name=\"Arial\"><a:majorFont>"+font+"</a:majorFont><a:minorFont>"+font+"</a:minorFont></a:fontScheme><a:fmtScheme name=\"Basic\"><a:fillStyleLst>"+fill+fill+fill+"</a:fillStyleLst><a:lnStyleLst><a:ln w=\"9525\">"+fill+"</a:ln><a:ln w=\"25400\">"+fill+"</a:ln><a:ln w=\"38100\">"+fill+"</a:ln></a:lnStyleLst><a:effectStyleLst><a:effectStyle><a:effectLst/></a:effectStyle><a:effectStyle><a:effectLst/></a:effectStyle><a:effectStyle><a:effectLst/></a:effectStyle></a:effectStyleLst><a:bgFillStyleLst>"+fill+fill+fill+"</a:bgFillStyleLst></a:fmtScheme></a:themeElements></a:theme>";
    }
    public static byte[] entry(ZipFile zip,String name)throws IOException{
        ZipEntry e=zip.getEntry(name);if(e==null)throw new IOException("Office parçası bulunamadı: "+name);
        try(InputStream in=zip.getInputStream(e)){return read(in,32*1024*1024);}
    }
    public static Document xml(ZipFile zip,String name)throws Exception{
        byte[] bytes=entry(zip,name);
        DocumentBuilderFactory f=DocumentBuilderFactory.newInstance();f.setNamespaceAware(true);
        // Reject DTDs/entities before parsing; UTF-16 and unknown XML encodings are rejected by design.
        String raw=new String(bytes,StandardCharsets.UTF_8);
        if(raw.indexOf('\u0000')>=0||raw.toUpperCase(Locale.ROOT).contains("<!DOCTYPE")||raw.toUpperCase(Locale.ROOT).contains("<!ENTITY"))throw new IOException("Güvensiz XML.");
        try{f.setFeature("http://apache.org/xml/features/disallow-doctype-decl",true);}catch(Exception ignored){}
        javax.xml.parsers.DocumentBuilder builder=f.newDocumentBuilder();
        builder.setEntityResolver((publicId,systemId)->{throw new org.xml.sax.SAXException("External entity blocked");});
        return builder.parse(new ByteArrayInputStream(bytes));
    }
    public static List<Element> elements(Node n,String local){
        NodeList list=n instanceof Document?((Document)n).getElementsByTagNameNS("*",local):((Element)n).getElementsByTagNameNS("*",local);
        List<Element> out=new ArrayList<>();for(int i=0;i<list.getLength();i++)out.add((Element)list.item(i));return out;
    }
    public static Element first(Node n,String local){List<Element> l=elements(n,local);return l.isEmpty()?null:l.get(0);}
    public static String text(Node n,String local){Element e=first(n,local);return e==null?"":e.getTextContent();}
    public static String allText(Node n,String local){StringBuilder b=new StringBuilder();for(Element e:elements(n,local))b.append(e.getTextContent());return b.toString();}
    public static String rid(Element e,String attr){return e.getAttributeNS(REL.substring(0,REL.length()-1),attr);}
    public static Map<String,String> relationships(ZipFile z,String part)throws Exception{
        int pos=part.lastIndexOf('/');String base=pos<0?"":part.substring(0,pos+1);
        String r=base+"_rels/"+part.substring(pos+1)+".rels";Map<String,String> out=new HashMap<>();
        if(z.getEntry(r)==null)return out;
        for(Element e:elements(xml(z,r),"Relationship")){
            if("External".equalsIgnoreCase(e.getAttribute("TargetMode")))continue;
            String target=e.getAttribute("Target").replace('\\','/');
            String path=target.startsWith("/")?target.substring(1):base+target;
            Deque<String> stack=new ArrayDeque<>();for(String p:path.split("/")){if(p.equals("..")){if(stack.isEmpty())throw new IOException("Geçersiz ilişki");stack.removeLast();}else if(!p.isEmpty()&&!p.equals("."))stack.add(p);}
            out.put(e.getAttribute("Id"),String.join("/",stack));
        }return out;
    }
    public static class Worksheet {
        public final String name;public final List<List<String>> rows;public final Map<Integer,Double> widths;
        Worksheet(String n,List<List<String>> r,Map<Integer,Double> w){name=n;rows=r;widths=Collections.unmodifiableMap(w);}
    }
    public static List<Worksheet> readXlsx(File file)throws Exception{
        List<Worksheet> out=new ArrayList<>();
        try(ZipFile zip=new ZipFile(file)){
            List<String> shared=new ArrayList<>();if(zip.getEntry("xl/sharedStrings.xml")!=null)for(Element e:elements(xml(zip,"xl/sharedStrings.xml"),"si"))shared.add(allText(e,"t"));
            Map<String,String> rels=relationships(zip,"xl/workbook.xml");
            int count=0;
            for(Element sheet:elements(xml(zip,"xl/workbook.xml"),"sheet")){
                
                String target=rels.get(rid(sheet,"id"));if(target==null)throw new IOException("Çalışma sayfası ilişkisi yok.");
                List<List<String>> rows=new ArrayList<>();
                Document sheetDoc=xml(zip,target);
                Map<Integer,Double> widths=new HashMap<>();
                for(Element c:elements(sheetDoc,"col"))try{
                    int lo=Math.max(1,Integer.parseInt(c.getAttribute("min"))),hi=Math.min(256,Integer.parseInt(c.getAttribute("max")));
                    double w=Double.parseDouble(c.getAttribute("width"));
                    if(Double.isFinite(w)&&w>=1&&w<=255)for(int col=lo;col<=hi;col++)widths.put(col-1,w);
                }catch(NumberFormatException ignored){}
                for(Element row:elements(sheetDoc,"row")){
                    List<String> cells=new ArrayList<>();
                    for(Element c:elements(row,"c")){
                        if(++count>50000)throw new IOException("En çok 50.000 hücre.");
                        String ref=c.getAttribute("r");int ci=0;
                        for(int i=0;i<ref.length()&&Character.isLetter(ref.charAt(i));i++){ci=ci*26+Character.toUpperCase(ref.charAt(i))-'A'+1;if(ci>256)throw new IOException("En çok 256 sütun.");}
                        ci=ci==0?cells.size():ci-1;
                        while(cells.size()<=ci)cells.add("");
                        String v=text(c,"v"),t=c.getAttribute("t");
                        if("s".equals(t)){int index=Integer.parseInt(v);v=shared.get(index);}
                        else if("inlineStr".equals(t))v=allText(c,"t");
                        else if("b".equals(t))v="1".equals(v)?"TRUE":"FALSE";
                        else if(v.isEmpty()&&first(c,"f")!=null)v="="+text(c,"f");
                        cells.set(ci,v);
                    }
                    if(!cells.isEmpty())rows.add(cells);
                }
                out.add(new Worksheet(sheet.getAttribute("name"),rows,widths));
            }
        }
        if(out.isEmpty())throw new IOException("Çalışma sayfası yok.");
        return out;
    }
}
