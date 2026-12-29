public class PreferencesV47Test {
    static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
    public static void main(String[] args){
        check(PreferencesV47.theme(null,false,false).equals("system"),"fresh follows system");
        check(PreferencesV47.theme(null,true,true).equals("dark"),"migrate dark");
        check(PreferencesV47.theme(null,false,true).equals("light"),"migrate light");
        check(PreferencesV47.theme("system",true,true).equals("system"),"new preferred");
        check(PreferencesV47.theme("invalid",true,true).equals("dark"),"invalid fallback");
        check(PreferencesV47.maxSide("high")==3600 && PreferencesV47.jpegQuality("high")==97,"high matches previous scanner");
        check(PreferencesV47.maxSide("balanced")==2600&&PreferencesV47.jpegQuality("balanced")==92,"balanced");
        check(PreferencesV47.maxSide("small")==1800&&PreferencesV47.jpegQuality("small")==82,"small");
        check(PreferencesV47.maxSide(null)==3600,"invalid quality");
        for(String f:new String[]{"PDF","JPG","PNG"})check(PreferencesV47.format(f).equals(f),"format "+f);
        check(PreferencesV47.format("bad").equals("PDF"),"invalid format");
        check(PreferencesV47.pdfMaxSide("balanced")==2200 && PreferencesV47.pdfJpegQuality("balanced")==82,"balanced PDF");
        check(PreferencesV47.pdfMaxSide("small")<PreferencesV47.pdfMaxSide("balanced") && PreferencesV47.pdfJpegQuality("small")<PreferencesV47.pdfJpegQuality("balanced"),"small PDF");
        System.out.println("PreferencesV47Test PASS: migration, themes, export quality, format.");
    }
}
