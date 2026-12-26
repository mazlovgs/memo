import java.io.*;
import java.util.*;
import java.util.zip.*;
import java.nio.charset.StandardCharsets;

/** Shared page geometry, wrapping, and editable OOXML creation. */
public final class TextDocumentV45 {
    private TextDocumentV45(){}
    public static float[] pageSize(String paper, boolean landscape) {
        float w,h;
        switch(paper){case "A5":w=419.53f;h=595.28f;break;case "Letter":w=612;h=792;break;case "A4":w=595.28f;h=841.89f;break;default:throw new IllegalArgumentException("Geçersiz kağıt boyutu.");}
        return landscape?new float[]{h,w}:new float[]{w,h};
    }
    public static float alignment(String align,float x,float lineWidth,float available) {
        if("center".equals(align))return x+(available-lineWidth)/2;
        if("right".equals(align))return x+available-lineWidth;
        if(!"left".equals(align))throw new IllegalArgumentException("Geçersiz hizalama.");
        return x;
    }
    @FunctionalInterface public interface Width {float measure(String text)throws Exception;}
    public static List<String> wrap(String input,float max,Width width)throws Exception{
        if(!Float.isFinite(max)||max<=0)throw new IllegalArgumentException("Geçersiz metin alanı.");
        List<String> result=new ArrayList<>();
        for(String paragraph:input.replace("\t","    ").split("\\r\\n|\\r|\\n",-1)){
            if(paragraph.isEmpty()){result.add("");continue;}
            int start=0;
            while(start<paragraph.length()){
                int end=start,lastSpace=-1;
                while(end<paragraph.length()){
                    int next=end+Character.charCount(paragraph.codePointAt(end));
                    if(width.measure(paragraph.substring(start,next))>max+.001f)break;
                    if(Character.isWhitespace(paragraph.codePointAt(end)))lastSpace=next;
                    end=next;
                }
                if(end==start)throw new IllegalArgumentException("Karakter sayfa genişliğine sığmıyor.");
                if(end<paragraph.length()&&lastSpace>start)end=lastSpace;
                result.add(paragraph.substring(start,end));
                start=end;
            }
        }
        return result;
    }
    static String xml(String s){return OfficeDocuments.esc(s);}
    private static void put(ZipOutputStream zip,String name,String text)throws IOException{
        zip.putNextEntry(new ZipEntry(name));zip.write(("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"+text).getBytes(StandardCharsets.UTF_8));zip.closeEntry();
    }
    private static final String W="http://schemas.openxmlformats.org/wordprocessingml/2006/main";
    private static final String R="http://schemas.openxmlformats.org/officeDocument/2006/relationships";
    private static final String PR="http://schemas.openxmlformats.org/package/2006/relationships";
    private static String para(String s,String align,int size,int line,int color,boolean bold){
        StringBuilder b=new StringBuilder("<w:p><w:pPr><w:jc w:val=\""+align+"\"/><w:spacing w:after=\"0\" w:line=\""+line+"\" w:lineRule=\"auto\"/></w:pPr><w:r><w:rPr><w:rFonts w:ascii=\"Arial\" w:hAnsi=\"Arial\" w:cs=\"Arial\"/>");
        b.append("<w:sz w:val=\"").append(size*2).append("\"/><w:szCs w:val=\"").append(size*2).append("\"/><w:color w:val=\"").append(String.format(Locale.ROOT,"%06X",color&0xffffff)).append("\"/>");
        if(bold)b.append("<w:b/>");
        b.append("</w:rPr><w:t xml:space=\"preserve\">").append(xml(s.replace("\t","    "))).append("</w:t></w:r></w:p>");
        return b.toString();
    }
    public static void docx(File output,String title,String body,String paper,boolean landscape,int margin,
                            int size,int linePercent,String align,int color,boolean bold,boolean numbers)throws IOException {
        float[] p=pageSize(paper,landscape);
        if(margin<18||margin>72||size<8||size>32||linePercent<100||linePercent>200)throw new IllegalArgumentException("Sayfa ayarları geçersiz.");
        alignment(align,0,1,1);
        String types="<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\"><Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/><Override PartName=\"/word/document.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml\"/>"
            +(numbers?"<Override PartName=\"/word/footer1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml\"/>":"")+"</Types>";
        try(ZipOutputStream zip=new ZipOutputStream(new BufferedOutputStream(new FileOutputStream(output)))){
            put(zip,"[Content_Types].xml",types);
            put(zip,"_rels/.rels","<Relationships xmlns=\""+PR+"\"><Relationship Id=\"rId1\" Type=\""+R+"/officeDocument\" Target=\"word/document.xml\"/></Relationships>");
            if(numbers){
                put(zip,"word/_rels/document.xml.rels","<Relationships xmlns=\""+PR+"\"><Relationship Id=\"rIdFooter\" Type=\""+R+"/footer\" Target=\"footer1.xml\"/></Relationships>");
                put(zip,"word/footer1.xml","<w:ftr xmlns:w=\""+W+"\"><w:p><w:pPr><w:jc w:val=\"center\"/></w:pPr><w:fldSimple w:instr=\" PAGE \"><w:r><w:t>1</w:t></w:r></w:fldSimple></w:p></w:ftr>");
            }
            zip.putNextEntry(new ZipEntry("word/document.xml"));
            Writer writer=new OutputStreamWriter(zip,StandardCharsets.UTF_8);
            writer.write("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><w:document xmlns:w=\""+W+"\" xmlns:r=\""+R+"\"><w:body>");
            if(!title.trim().isEmpty())writer.write(para(title,align,Math.min(40,size+8),240, color,true));
            for(String s:body.split("\\r\\n|\\r|\\n",-1))writer.write(para(s,align,size,Math.round(linePercent*2.4f),color,bold));
            writer.write("<w:sectPr>"+(numbers?"<w:footerReference w:type=\"default\" r:id=\"rIdFooter\"/>":"")
                +"<w:pgSz w:w=\""+Math.round(p[0]*20)+"\" w:h=\""+Math.round(p[1]*20)+"\""+(landscape?" w:orient=\"landscape\"":"")+"/><w:pgMar w:top=\""+margin*20+"\" w:right=\""+margin*20+"\" w:bottom=\""+margin*20+"\" w:left=\""+margin*20+"\" w:header=\"240\" w:footer=\"240\" w:gutter=\"0\"/></w:sectPr></w:body></w:document>");
            writer.flush();zip.closeEntry();
        }
    }
}
