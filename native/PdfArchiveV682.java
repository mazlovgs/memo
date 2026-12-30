import com.tom_roush.pdfbox.pdmodel.PDDocument;
import com.tom_roush.pdfbox.pdmodel.common.PDMetadata;
import com.tom_roush.pdfbox.pdmodel.graphics.color.PDOutputIntent;
import java.io.InputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;

/** Common archive initialization, independently validated on the JVM.
 * Does not claim the resulting whole document is PDF/A conformant. */
public final class PdfArchiveV682 {
    private PdfArchiveV682(){}
    public static void initialize(PDDocument doc,String profile,InputStream srgb)throws IOException{
        if(!"1b".equals(profile)&&!"2b".equals(profile)&&!"3b".equals(profile))throw new IOException("Unsupported archive profile");
        doc.setVersion("1b".equals(profile)?1.4f:1.7f);
        PDOutputIntent intent=new PDOutputIntent(doc,srgb);
        intent.setInfo("sRGB IEC61966-2.1");
        intent.setOutputCondition("sRGB IEC61966-2.1");
        intent.setOutputConditionIdentifier("sRGB IEC61966-2.1");
        intent.setRegistryName("http://www.color.org");
        doc.getDocumentCatalog().addOutputIntent(intent);
        String xmp="<?xpacket begin=\"\uFEFF\" id=\"W5M0MpCehiHzreSzNTczkc9d\"?>\n"
          +"<x:xmpmeta xmlns:x=\"adobe:ns:meta/\"><rdf:RDF xmlns:rdf=\"http://www.w3.org/1999/02/22-rdf-syntax-ns#\">"
          +"<rdf:Description rdf:about=\"\" xmlns:pdfaid=\"http://www.aiim.org/pdfa/ns/id/\"><pdfaid:part>"+profile.charAt(0)+"</pdfaid:part><pdfaid:conformance>B</pdfaid:conformance></rdf:Description>"
          +"</rdf:RDF></x:xmpmeta><?xpacket end=\"w\"?>";
        PDMetadata metadata=new PDMetadata(doc);
        metadata.importXMPMetadata(xmp.getBytes(StandardCharsets.UTF_8));
        doc.getDocumentCatalog().setMetadata(metadata);
    }
}
