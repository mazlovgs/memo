import java.util.Locale;
/** Native PDF font evidence only. Embedded font availability in Office is
 * not guaranteed; aliases use ordinary editable font names. */
public final class PdfFontStyleV698 {
    private PdfFontStyleV698(){}
    public static final class Style { private final String family;private final boolean bold,italic; Style(String family,boolean bold,boolean italic){this.family=family;this.bold=bold;this.italic=italic;} public String family(){return family;} public boolean bold(){return bold;} public boolean italic(){return italic;} }
    public static Style fromName(String raw){
        String name=raw==null?"":raw.replaceFirst("^[A-Z]{6}\\+","").trim();
        String lower=name.toLowerCase(Locale.ROOT);
        boolean bold=lower.matches(".*(?:bold|heavy|black|demi|semibold).*"),italic=lower.matches(".*(?:italic|oblique).*" );
        String family;
        if(lower.contains("times")||lower.contains("nimbusroman"))family="Times New Roman";
        else if(lower.contains("courier")||lower.contains("nimbusmono"))family="Courier New";
        else if(lower.contains("arial")||lower.contains("helvetica")||lower.contains("nimbussans"))family="Arial";
        else if(lower.contains("calibri"))family="Calibri";
        else if(lower.contains("cambria"))family="Cambria";
        else if(lower.contains("aptos"))family="Aptos";
        else if(lower.contains("verdana"))family="Verdana";
        else if(lower.contains("georgia"))family="Georgia";
        else if(lower.contains("dejavusans"))family="DejaVu Sans";
        else if(lower.contains("dejavuserif"))family="DejaVu Serif";
        else if(lower.contains("liberationsans"))family="Liberation Sans";
        else if(lower.contains("liberationserif"))family="Liberation Serif";
        else if(lower.contains("garamond"))family="Garamond";
        else if(lower.contains("notosans"))family="Noto Sans";
        else if(lower.contains("notoserif"))family="Noto Serif";
        else{
            String base=name.replaceFirst("(?i)(?:[-_ ]?(?:semibold|demibold|bold|black|heavy|regular|roman|medium|light|book|italic|oblique))+(?:PSMT|MT)?$","").replaceFirst("(?i)(?:PSMT|MT)$","").replaceAll("[-_]+"," ").replaceAll("[^\\p{L}\\p{N} .]","").trim();
            family=base.isEmpty()||base.length()>80?(lower.contains("serif")&&!lower.contains("sans")?"Times New Roman":"Arial"):base;
        }
        return new Style(family,bold,italic);
    }
}
