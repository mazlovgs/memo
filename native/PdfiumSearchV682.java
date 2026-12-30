import android.annotation.TargetApi;
import android.graphics.pdf.PdfRenderer;
import android.os.ParcelFileDescriptor;
import java.io.File;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

/** Additional system PDFium text search on Android 15+. Never replaces existing PDFBox results. */
@TargetApi(35)
public final class PdfiumSearchV682 {
    private PdfiumSearchV682(){}
    public static List<Integer> additionalMatches(File file,String query,List<Integer> known){
        List<Integer> found=new ArrayList<>();
        if(android.os.Build.VERSION.SDK_INT<35||query.isEmpty()||file.length()>200L*1024*1024)return found;
        String needle=query.toLowerCase(Locale.ROOT);
        try(ParcelFileDescriptor fd=ParcelFileDescriptor.open(file,ParcelFileDescriptor.MODE_READ_ONLY);
            PdfRenderer renderer=new PdfRenderer(fd)){
            for(int i=0;i<Math.min(renderer.getPageCount(),300);i++){
                if(known.contains(i))continue;
                try(PdfRenderer.Page page=renderer.openPage(i)){
                    if(!page.searchText(query).isEmpty()){found.add(i);continue;}
                    for(android.graphics.pdf.content.PdfPageTextContent content:page.getTextContents()){
                        if(content.getText().toLowerCase(Locale.ROOT).contains(needle)){found.add(i);break;}
                    }
                }catch(Exception|LinkageError ignored){/* existing results preserved */}
            }
        }catch(Exception|LinkageError ignored){/* old device or unsupported PDF */}
        return found;
    }
}
