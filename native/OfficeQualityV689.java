import java.io.*;
import java.util.*;
import java.util.zip.*;
/** Structural gate for our own rich OOXML output, not a visual or OCR accuracy certificate. */
public final class OfficeQualityV689 {
    private OfficeQualityV689(){}
    public static void verifyPresentation(File file,List<TospikDocumentV688.Page> expected)throws Exception{
        var parts=OfficeEditorV679.preview(file,false);
        if(parts.size()!=expected.size())throw new IOException("Slide count mismatch");
        try(ZipFile zip=new ZipFile(file)){
            for(int i=0;i<parts.size();i++){
                var pages=(List<?>)parts.get(i).get("richPages");
                if(pages==null||pages.size()!=1)throw new IOException("Missing slide preview");
                var objects=(List<?>)((Map<?,?>)pages.get(0)).get("objects");
                List<String> texts=new ArrayList<>();int media=0;
                for(Object raw:objects){Map<?,?> o=(Map<?,?>)raw;
                    if("text".equals(o.get("kind")))texts.add(String.valueOf(o.get("text")));
                    if("image".equals(o.get("kind"))){media++;Object path=o.get("mediaPath");if(!(path instanceof String)||zip.getEntry((String)path)==null)throw new IOException("Missing slide media");}
                }
                List<String> wanted=new ArrayList<>();for(var t:expected.get(i).text)wanted.add(t.value);
                if(!texts.equals(wanted)||media!=expected.get(i).media.size())throw new IOException("Slide object mismatch");
            }
        }
    }
    public static void verifyRich(File file,List<TospikDocumentV688.Page> expected)throws Exception{
        var parts=OfficeEditorV679.preview(file,false);
        var pages=(List<?>)parts.get(0).get("richPages");
        if(pages==null||pages.size()!=expected.size())throw new IOException("Office page count mismatch");
        try(ZipFile zip=new ZipFile(file)){
            for(int i=0;i<pages.size();i++){
                var objects=(List<?>)((Map<?,?>)pages.get(i)).get("objects");
                List<String> text=new ArrayList<>();int media=0,shapes=0;
                for(Object raw:objects){
                    Map<?,?> object=(Map<?,?>)raw;
                    if("image".equals(object.get("kind"))){
                        Object path=object.get("mediaPath");if(!(path instanceof String)||zip.getEntry((String)path)==null||zip.getEntry((String)path).getSize()<=0)throw new IOException("Missing image");
                        media++;
                    }else if("text".equals(object.get("kind")))text.add(String.valueOf(object.get("text")));else if("shape".equals(object.get("kind")))shapes++;
                }
                List<String> wanted=new ArrayList<>();for(var t:expected.get(i).text)wanted.add(t.value);
                if(media!=expected.get(i).media.size()||shapes!=expected.get(i).shapes.size()||!text.equals(wanted))throw new IOException("Office object count/content mismatch");
            }
        }
    }
}
