/** Evidence-only OCR ranking. No spelling correction or invented content. */
public final class OcrQualityV684 {
    private OcrQualityV684(){}
    public static double score(String text, double confidence) {
        if(text==null||text.trim().isEmpty())return 0;
        int useful=0,other=0,words=0,run=0;
        for(int cp:text.codePoints().toArray()){
            if(Character.isLetterOrDigit(cp)){useful++;run++;}
            else {if(run>=2)words++;run=0;if(!Character.isWhitespace(cp)&&!Character.isLetterOrDigit(cp))other++;}
        }
        if(run>=2)words++;
        double conf=Double.isFinite(confidence)&&confidence>=0&&confidence<=1?confidence:.5;
        return (useful+3.0*words)*(.25+.75*conf)/(1.0+other/(double)Math.max(1,useful));
    }
    public static boolean reliable(String text,double confidence,int words){
        return words>=8&&confidence>=.87&&score(text,confidence)>=35;
    }
}
