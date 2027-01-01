import java.awt.image.BufferedImage;
import java.io.*;
import java.nio.file.*;
import java.util.*;
import javax.imageio.ImageIO;
/** Desktop policy probe: Java ImageIO, not Android Bitmap.compress. */
public final class ScanProbeV703 {
    public static void main(String[] args)throws Exception{
        Path src=Paths.get(args[0]),out=Paths.get(args[1]);Files.createDirectories(out);
        String[] profiles={"low","medium","high","custom"};
        try(java.util.stream.Stream<Path> files=Files.list(src)){
            for(Path file:(Iterable<Path>)files.filter(p->p.toString().endsWith(".png")).sorted()::iterator){
                String stem=file.getFileName().toString().replace(".png","");BufferedImage im=ImageIO.read(file.toFile());
                if(!V703ScanCompressionTest.scan(im)){System.out.println(stem+",rejected_scan_like");continue;}
                for(String level:profiles){
                    int start=ScanCompressionV703.quality(level,50);boolean ok=false;
                    for(int q:new int[]{start,Math.min(98,start+6),98}){
                        byte[] encoded=V703ScanCompressionTest.jpeg(im,q);
                        ScanCompressionV703.Quality score=V703ScanCompressionTest.score(im,ImageIO.read(new ByteArrayInputStream(encoded)));
                        if(score.accepted()){
                            Files.write(out.resolve(stem+"-"+level+".jpg"),encoded);
                            System.out.printf(Locale.ROOT,"%s,%s,%d,%d,%.5f,%.6f,%.6f,%.5f%n",stem,level,q,encoded.length,score.mae(),score.severeFraction(),score.edgeRetention(),score.colorMae());ok=true;break;
                        }
                    }
                    if(!ok)System.out.println(stem+","+level+",quality_rejected");
                }
            }
        }
    }
}
