import java.io.*;import javax.imageio.ImageIO;
public class CompactTrial{public static void main(String[] args)throws Exception{
 var im=ImageIO.read(new File("benchmarks/v688/registration.png"));int w=im.getWidth(),h=im.getHeight();int[] p=im.getRGB(0,0,w,h,null,0,w);
 for(int psm:new int[]{3,11}){
 var words=V688RegressionTest.words(new File("benchmarks/v688/form-"+psm+".tsv"));var exact=TableGridV674.detect(p,w,h,595,842,words);var base=FormGridV679.compact(TableGridV674.detectForm677(p,w,h,595,842,words));var detail=FormGridV679.compact(TableGridV674.detectForm684(p,w,h,595,842,words,true,true));var page=TospikDocumentV688.page("form",w,h,words,TospikDocumentV688.Source.OCR,"fixture");
 var chosen=EngineManagerV688.choose(page,exact,base,detail,DocumentEngineV685.compact(detail,w,h,595,842,words),DocumentEngineV685.compact(null,w,h,595,842,words));var old=chosen.grid;var n=FormCompactV690.reduce(old,words);
 System.out.println(psm+" old cols="+old.cols()+" new cols="+n.cols()+" old rule="+TospikEngineManagerV686.ruleLength(old)+" new rule="+TospikEngineManagerV686.ruleLength(n));}}
}
