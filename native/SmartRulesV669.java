import java.math.BigDecimal;
import java.text.Normalizer;
import java.util.*;
import java.util.regex.*;

/** Pure, bounded local document heuristics. All extracted values are candidates. */
public final class SmartRulesV669 {
    private SmartRulesV669(){}
    private static final String AMOUNT="[-−]?(?:\\d{1,3}(?:[., \\u00a0]\\d{3})+|\\d+)[.,]\\d{2}";
    private static final Pattern MONEY=Pattern.compile("(?<![\\d.,])("+AMOUNT+")(?![\\d.,%])");
    private static final Pattern ITEM=Pattern.compile("(?iu)^(.{2,140}?)\\s+("+AMOUNT+")\\s*(?:EUR|USD|CHF|GBP|TRY|€|₺|£)?\\s*[A-Z*]?$");
    private static final Pattern META=Pattern.compile("(?iu)^(?:total|subtotal|sub total|summe|gesamt(?:betrag|summe)?|endbetrag|zahlbetrag|zu zahlen|netto|brutto|mwst|ust|vat|kdv|steuer|vergi|net|gross|bar|cash|card|kart|bankomat|visa|mastercard|rückgeld|change|gegeben|bezahlt|toplam|ara toplam|ödenecek|nakit|para üstü|datum|date|tarih|rechnung|beleg|bon|fatura|receipt|invoice|terminal|uid|tel|telefon|danke|thank you|rabatt|discount|indirim|zwischen)(?:\\b|:)");

    public static BigDecimal amount(String raw){
        if(raw==null)return null;
        String s=raw.trim().replace("−","-").replaceAll("[\\s\\u00a0]","");
        if(!s.matches(AMOUNT))return null;
        int split=Math.max(s.lastIndexOf(','),s.lastIndexOf('.'));
        try{return new BigDecimal(s.substring(0,split).replace(",","").replace(".","")+"."+s.substring(split+1));}
        catch(NumberFormatException e){return null;}
    }
    public static String currency(String raw){
        String s=raw==null?"":raw.trim().toUpperCase(Locale.ROOT);
        switch(s){case "€":return "EUR";case "₺":case "TL":return "TRY";case "£":return "GBP";case "EUR":case "TRY":case "GBP":case "USD":case "CHF":return s;default:return "";}
    }
    public static String category(String raw){
        String s=normalize(raw);
        if(s.matches("(?s).*\\b(?:supermarkt|supermarket|lebensmittel|grocery|billa|spar|hofer|lidl|aldi|migros|market|weizenmehl|milch|brot|ekmek|sut|obst)\\b.*"))return "groceries";
        if(s.matches("(?s).*\\b(?:apotheke|pharmacy|eczane|arzt|doctor|hospital|hastane)\\b.*"))return "health";
        if(s.matches("(?s).*\\b(?:restaurant|cafe|gasthaus|lokanta|imbiss|pizza|kaffee)\\b.*"))return "food";
        if(s.matches("(?s).*\\b(?:tankstelle|fuel|diesel|benzin|otopark|parking|fahrkarte|ticket|bahn)\\b.*"))return "transport";
        if(s.matches("(?s).*\\b(?:rechnung|invoice|fatura|quittung|kassenbon|receipt|fis)\\b.*"))return "receipt";
        if(s.matches("(?s).*\\b(?:lebenslauf|resume|curriculum vitae|ozgecmis)\\b.*"))return "resume";
        if(s.matches("(?s).*\\b(?:vertrag|contract|sozlesme)\\b.*"))return "contract";
        if(s.matches("(?s).*\\b(?:formular|application form|basvuru formu)\\b.*"))return "form";
        return "";
    }
    private static String normalize(String s){return Normalizer.normalize(s==null?"":s,Normalizer.Form.NFD).replaceAll("\\p{M}+","").toLowerCase(Locale.ROOT).replace('ı','i');}
    public static List<Map<String,String>> receiptItems(String raw){
        List<Map<String,String>> out=new ArrayList<>();
        boolean finished=false;
        for(String line:raw.split("\\R")){
            String s=line.trim(); if(s.length()>180||s.isEmpty())continue;
            if(META.matcher(s).find()){
                if(s.matches("(?iu)^(?:total|summe|gesamt(?:betrag|summe)?|endbetrag|zahlbetrag|zu zahlen|toplam|ödenecek)(?:\\b|:).*"))finished=true;
                continue;
            }
            if(finished)continue;
            Matcher qtyNext=Pattern.compile("(?iu)^(\\d+(?:[.,]\\d{1,3})?)\\s*[x×*]\\s*("+AMOUNT+")\\s*(?:EUR|€)?$").matcher(s);
            if(qtyNext.matches()&&!out.isEmpty()){
                Map<String,String> prior=out.get(out.size()-1);
                BigDecimal unit=amount(qtyNext.group(2)), extended=amount(prior.get("amount"));
                try{BigDecimal quantity=new BigDecimal(qtyNext.group(1).replace(',','.'));if(unit!=null&&extended!=null&&quantity.multiply(unit).subtract(extended).abs().compareTo(new BigDecimal("0.02"))<=0){prior.put("quantity",quantity.toPlainString());prior.put("unitPrice",unit.toPlainString());}}catch(NumberFormatException ignored){}
                continue;
            }
            Matcher m=ITEM.matcher(s);
            if(!m.matches())continue;
            String name=m.group(1).trim();
            if(!name.matches(".*\\p{L}.*")||name.contains("@")||name.matches("(?iu).*(?:www\\.|https?://|straße|strasse|straße|gasse).*"))continue;
            String qty="",unit="";
            Matcher q=Pattern.compile("(?iu)^(\\d+(?:[.,]\\d{1,3})?)\\s*[x×*]\\s*(?:("+AMOUNT+")\\s+)?(.+)").matcher(name);
            if(q.matches()){qty=q.group(1);unit=q.group(2)==null?"":q.group(2);name=q.group(3).trim();}
            if(!name.matches(".*\\p{L}.*"))continue;
            BigDecimal price=amount(m.group(2));if(price==null)continue;
            Map<String,String> r=new LinkedHashMap<>();
            r.put("name",name);r.put("quantity",qty);r.put("unitPrice",unit);r.put("amount",price.toPlainString());out.add(r);
            if(out.size()>=200)break;
        }
        return out;
    }
    public static String cleanName(String name){
        String s=(name==null?"":name).replaceAll("[^\\p{L}\\p{N} _.-]"," ").replaceAll("\\s+"," ").replaceAll("^[. ]+|[. ]+$","").trim();
        if(s.length()>70)s=s.substring(0,70).trim();
        return s.isEmpty()?"Tospik":s;
    }
    public static Map<String,Object> receipt(String raw){
        Map<String,String> base=ProRulesV65.receipt(raw);
        Map<String,Object> result=new LinkedHashMap<>(base);
        String cat=category(raw);
        List<Map<String,String>> rows=receiptItems(ProRulesV65.normalizeReceiptSpacingV671(raw));
        // Reject a guessed merchant if it is actually a detected product.
        String seller=base.get("seller");
        if(rows.stream().anyMatch(r->r.get("name").equalsIgnoreCase(seller))||normalize(seller).matches("(?s).*\\b(?:weizenmehl|vollmilch|milch|brot|eier|butter|zucker|mehl|ekmek|un|sut|yumurta|flour|milk|bread|eggs)\\b.*")&&!normalize(seller).matches("(?s).*\\b(?:ag|gmbh|kg|ltd|market|supermarkt|supermarket|billa|spar|hofer|lidl|aldi|migros)\\b.*"))result.put("seller","");
        // A VAT breakdown may be printed as: 10,00% 3,58 0,28 3,86.
        // Accept it only when the arithmetic agrees exactly and gross matches
        // an independently recognized total, or a single unambiguous tax row.
        Pattern breakdown=Pattern.compile("(?iu)^\\s*[A-Z]?\\s*(\\d{1,2}(?:[.,]\\d{1,2})?)\\s*%\\s+("+AMOUNT+")\\s+("+AMOUNT+")\\s+("+AMOUNT+")\\s*$");
        BigDecimal netSum=BigDecimal.ZERO,taxSum=BigDecimal.ZERO,grossSum=BigDecimal.ZERO;
        int valid=0;
        for(String line:raw.split("\\R")){
            Matcher m=breakdown.matcher(line);
            if(!m.matches())continue;
            BigDecimal first=amount(m.group(2)),second=amount(m.group(3)),gross=amount(m.group(4));
            if(first==null||second==null||gross==null||first.signum()<0||second.signum()<0||first.add(second).compareTo(gross)!=0)continue;
            BigDecimal rate=new BigDecimal(m.group(1).replace(',','.'));
            BigDecimal tolerance=new BigDecimal("0.02");
            boolean netFirst=first.multiply(rate).movePointLeft(2).subtract(second).abs().compareTo(tolerance)<=0;
            boolean taxFirst=second.multiply(rate).movePointLeft(2).subtract(first).abs().compareTo(tolerance)<=0;
            if(netFirst==taxFirst&&first.compareTo(second)!=0)continue;
            if(!netFirst&&!taxFirst)continue;
            BigDecimal net=netFirst?first:second,tax=netFirst?second:first;
            netSum=netSum.add(net);taxSum=taxSum.add(tax);grossSum=grossSum.add(gross);valid++;
        }
        BigDecimal recognized=amount(base.get("total"));
        if(valid>0&&recognized!=null&&grossSum.compareTo(recognized)==0){
            result.put("net",netSum.toPlainString());result.put("tax",taxSum.toPlainString());
        }
        result.put("items",rows);
        result.put("warningsV673",receiptWarningsV673(result));
        result.put("categoryId",cat);
        result.put("suggestedName",cleanName(String.join(" ",Arrays.asList((String)result.get("seller"),base.get("date"))))+".pdf");
        return result;
    }

    /** Merge independent OCR passes, not text rows from different geometries. */
    public static Map<String,Object> mergeReceiptsV671(List<Map<String,Object>> passes){
        if(passes.isEmpty())return receipt("");
        Map<String,Object> merged=new LinkedHashMap<>();
        List<String> fields=Arrays.asList("seller","date","total","tax","net","time","currency","payment","number","categoryId");
        for(String field:fields){
            Map<String,String> values=new LinkedHashMap<>();
            Map<String,Integer> votes=new LinkedHashMap<>();
            for(Map<String,Object> pass:passes){
                String v=Objects.toString(pass.get(field),"").trim();if(v.isEmpty())continue;
                String key=normalize(v);
                if(Arrays.asList("tax","net","total").contains(field)){
                    BigDecimal money=amount(v);if(money==null)continue;key=money.toPlainString();
                }
                values.putIfAbsent(key,v);int weight=1;
                if(field.equals("seller")&&key.matches(".*\\b(?:gmbh|ag|kg|ltd|lidl|hofer|billa|spar|aldi|migros)\\b.*"))weight=3;
                votes.merge(key,weight,Integer::sum);
            }
            int best=0;String choice="";boolean tied=false;
            for(Map.Entry<String,Integer> vote:votes.entrySet()){
                if(vote.getValue()>best){best=vote.getValue();choice=values.get(vote.getKey());tied=false;}
                else if(vote.getValue()==best)tied=true;
            }
            merged.put(field,tied?"":choice);
        }
        BigDecimal total=amount(Objects.toString(merged.get("total"),""));
        BigDecimal tax=amount(Objects.toString(merged.get("tax"),""));
        BigDecimal net=amount(Objects.toString(merged.get("net"),""));
        if(total!=null&&net!=null&&tax!=null&&net.add(tax).compareTo(total)!=0){merged.put("tax","");merged.put("net","");}
        merged.put("gross",merged.get("total"));
        Map<String,Object> source=passes.get(0);
        for(Map<String,Object> pass:passes){
            if(Objects.equals(pass.get("total"),merged.get("total"))&&!Objects.toString(merged.get("total"),"").trim().isEmpty()){source=pass;break;}
        }
        merged.put("items",source.getOrDefault("items",Collections.emptyList()));
        StringJoiner raw=new StringJoiner("\n\n—— OCR ——\n\n");
        for(Map<String,Object> pass:passes){String v=Objects.toString(pass.get("rawText"),"");if(!v.trim().isEmpty())raw.add(v);}
        merged.put("rawText",raw.toString());
        List<String> warnings=receiptWarningsV673(merged);
        Set<BigDecimal> totals=new HashSet<>();
        for(Map<String,Object> pass:passes){
            BigDecimal candidate=amount(Objects.toString(pass.get("total"),""));
            if(candidate!=null)totals.add(candidate.stripTrailingZeros());
        }
        if(totals.size()>1)warnings.add("totalConflict");
        merged.put("warningsV673",warnings);return merged;
    }

    private static final Map<String,Pattern> SENSITIVE=new LinkedHashMap<>();
    static{
        SENSITIVE.put("email",Pattern.compile("(?iu)\\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}\\b"));
        SENSITIVE.put("iban",Pattern.compile("(?i)\\b[A-Z]{2}\\s*\\d{2}(?:[ ]?[A-Z0-9]){11,30}\\b"));
        SENSITIVE.put("phone",Pattern.compile("(?<!\\d)(?:\\+|00)\\d{1,3}(?:[ .()-]*\\d){7,13}(?!\\d)"));
        SENSITIVE.put("identity",Pattern.compile("(?iu)(?:TC\\s*(?:Kimlik|No)|Sozialversicherung(?:snummer)?|SSN|ID\\s*(?:No|Number))\\s*[:#]?\\s*[\\d -]{6,24}"));
    }
    public static List<Map<String,Object>> sensitive(List<? extends Map<String,?>> regions,int page){
        List<Map<String,Object>> out=new ArrayList<>();
        for(Map<String,?> r:regions){
            String text=String.valueOf(r.get("text"));String type=null;
            for(Map.Entry<String,Pattern> p:SENSITIVE.entrySet())if(p.getValue().matcher(text).find()){type=p.getKey();break;}
            if(type==null)continue;
            try{
                double x=num(r,"x"),y=num(r,"y"),w=num(r,"width"),h=num(r,"height");
                // Redact the entire OCR region rather than assume uniform glyph widths.
                ProRulesV65.maskPixels(x,y,w,h,1000,1000);
                Map<String,Object> m=new LinkedHashMap<>();m.put("page",page);m.put("x",x);m.put("y",y);m.put("w",w);m.put("h",h);m.put("type",type);out.add(m);
                if(out.size()>=100)break;
            }catch(RuntimeException ignored){}
        }
        return out;
    }
    private static double num(Map<String,?> r,String k){return ((Number)r.get(k)).doubleValue();}
    public static boolean blank(int[] argb,int w,int h){
        if(w<1||h<1||argb.length!=(long)w*h)return false;
        int nonWhite=0,dark=0;
        for(int p:argb){
            int r=(p>>16)&255,g=(p>>8)&255,b=p&255;
            if(Math.min(r,Math.min(g,b))<245)nonWhite++;
            if(Math.min(r,Math.min(g,b))<200)dark++;
        }
        // Extremely conservative: a tiny dark mark is not a blank page.
        return dark==0 && nonWhite<=Math.max(1,argb.length/10000);
    }
    public static int gutter(int[] argb,int w,int h){
        if(w<40||h<40||argb.length!=(long)w*h)return w/2;
        int start=(int)(w*.40),end=(int)(w*.60),best=w/2;double bestScore=0;
        for(int x=start;x<=end;x++){
            int dark=0,samples=0;
            for(int y=h/10;y<h*9/10;y+=2){
                int p=argb[y*w+x],l=((p>>16)&255)*3+((p>>8)&255)*6+(p&255);
                if(l<1150)dark++;samples++;
            }
            double score=(double)dark/samples;
            // Do not mistake ordinary text for a continuous book gutter.
            if(score>bestScore){bestScore=score;best=x;}
        }
        return bestScore>=.72?best:w/2;
    }
    /** Detect a continuous dark spine in upper and lower portions independently. */
    public static double[] gutterLineV671(int[] pixels,int w,int h){
        if(w<40||h<40||pixels.length!=(long)w*h)return new double[]{.5,.5};
        // A book fold can be a light-gray shadow, not a black line.
        // Look for a narrow local valley in six disjoint bands. Reject
        // text columns and ambiguous competing valleys by continuity.
        double[] shadow=creaseV695(pixels,w,h);
        if(shadow!=null)return shadow;
        double[] x=new double[2],confidence=new double[2];
        for(int band=0;band<2;band++){
            int top=(int)(h*(band==0?.12:.61)),bottom=(int)(h*(band==0?.39:.88));
            int best=w/2;double score=0;
            for(int col=(int)(w*.35);col<=(int)(w*.65);col++){
                int hits=0,n=0;
                for(int y=top;y<bottom;y+=2){
                    int p=pixels[y*w+col];int l=((p>>16)&255)*3+((p>>8)&255)*6+(p&255);
                    if(l<1150)hits++;n++;
                }
                double v=n==0?0:(double)hits/n;
                if(v>score){score=v;best=col;}
            }
            x[band]=(double)best/w;confidence[band]=score;
        }
        if(Math.min(confidence[0],confidence[1])<.65||Math.abs(x[0]-x[1])>.16){
            double center=(double)gutter(pixels,w,h)/w;return new double[]{center,center};
        }
        double slope=(x[1]-x[0])/.49;
        return new double[]{Math.max(.15,Math.min(.85,x[0]-.255*slope)),Math.max(.15,Math.min(.85,x[1]+.255*slope))};
    }
    /** Orientation hint only: strong horizontal fold, no competing vertical fold.
     * Text reading direction still needs user confirmation. */
    public static boolean sidewaysBookV696(int[] pixels,int w,int h){
        if(w<40||h<=w||pixels.length!=(long)w*h||creaseV695(pixels,w,h)!=null)return false;
        int[] rotated=new int[pixels.length];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++)rotated[(w-1-x)*h+y]=pixels[y*w+x];
        return creaseV695(rotated,h,w)!=null;
    }
    private static int grayV695(int p){return (30*((p>>>16)&255)+59*((p>>>8)&255)+11*(p&255))/100;}
    private static double[] creaseV695(int[] p,int w,int h){
        int n=6,side=Math.max(3,w/50);
        double[] xs=new double[n];
        for(int b=0;b<n;b++){
            int top=(int)(h*(.08+.14*b)),bottom=(int)(h*(.20+.14*b));
            double best=0;int bx=0;
            for(int x=(int)(w*.34);x<(int)(w*.66);x++){
                int hits=0,count=0;double sum=0;
                for(int y=top;y<bottom;y+=2){
                    int center=grayV695(p[y*w+x]);
                    int l=grayV695(p[y*w+x-side]),r=grayV695(p[y*w+x+side]);
                    int contrast=Math.min(l,r)-center;
                    if(contrast>=16){hits++;sum+=Math.min(90,contrast);}
                    count++;
                }
                double score=count>0&&hits>=count*.70?sum/count:0;
                if(score>best){best=score;bx=x;}
            }
            if(best<16)return null;
            xs[b]=(double)bx/w;
        }
        double mean=0,xy=0,xx=0;
        for(int i=0;i<n;i++)mean+=xs[i]/n;
        for(int i=0;i<n;i++){double t=.14+.14*i-.49;xy+=t*(xs[i]-mean);xx+=t*t;}
        double slope=xy/xx;
        if(Math.abs(slope)>.23)return null;
        for(int i=0;i<n;i++)if(Math.abs(xs[i]-(mean+slope*(.14+.14*i-.49)))>.025)return null;
        return new double[]{Math.max(.15,Math.min(.85,mean-.49*slope)),Math.max(.15,Math.min(.85,mean+.51*slope))};
    }
    /** Broad blown-out patch surrounded by darker material; hint only. */
    public static boolean glareV671(int[] pixels,int w,int h){
        if(w<24||h<24||pixels.length!=(long)w*h)return false;
        int rx=Math.max(2,w/24),ry=Math.max(2,h/24);
        for(int y=ry*3;y<h-ry*3;y+=ry)for(int x=rx*3;x<w-rx*3;x+=rx){
            int bright=0,n=0,ring=0,ringN=0;
            for(int dy=-2*ry;dy<=2*ry;dy++)for(int dx=-2*rx;dx<=2*rx;dx++){
                int p=pixels[(y+dy)*w+x+dx];
                int low=Math.min((p>>16)&255,Math.min((p>>8)&255,p&255));
                if(Math.abs(dx)<=rx&&Math.abs(dy)<=ry){n++;if(low>=250)bright++;}
                else {ringN++;if(low<205)ring++;}
            }
            if(bright>.94*n&&ring>.45*ringN)return true;
        }
        return false;
    }
    public static Map<String,Object> diff(String a,String b){
        List<String> x=lines(a),y=lines(b);
        Map<String,Object> result=new LinkedHashMap<>();
        boolean truncated=x.size()>400||y.size()>400;
        x=x.subList(0,Math.min(x.size(),400));y=y.subList(0,Math.min(y.size(),400));
        int[][] lcs=new int[x.size()+1][y.size()+1];
        for(int i=x.size()-1;i>=0;i--)for(int j=y.size()-1;j>=0;j--)lcs[i][j]=x.get(i).equals(y.get(j))?1+lcs[i+1][j+1]:Math.max(lcs[i+1][j],lcs[i][j+1]);
        List<String> removed=new ArrayList<>(),added=new ArrayList<>();int i=0,j=0;
        while(i<x.size()||j<y.size()){
            if(i<x.size()&&j<y.size()&&x.get(i).equals(y.get(j))){i++;j++;}
            else if(j==y.size()||(i<x.size()&&lcs[i+1][j]>=lcs[i][j+1]))removed.add(x.get(i++));
            else added.add(y.get(j++));
        }
        result.put("removed",removed);result.put("added",added);result.put("truncated",truncated);return result;
    }
    private static List<String> lines(String s){
        List<String> out=new ArrayList<>();for(String r:s.split("\\R")){String v=r.trim().replaceAll("\\s+"," ");if(!v.isEmpty())out.add(v.length()>500?v.substring(0,500):v);}return out;
    }
    public static List<Map<String,Object>> formCandidates(List<? extends Map<String,?>> regions,int page){
        List<Map<String,Object>> out=new ArrayList<>();
        Pattern marker=Pattern.compile("(?iu)^\\s*(.{2,70}?)(?:\\s*[:：]\\s*|\\s+)(_{3,}|[.·]{4,})\\s*$");
        for(Map<String,?> r:regions)try{
            String t=String.valueOf(r.get("text"));Matcher m=marker.matcher(t);
            if(!m.matches())continue;
            double x=num(r,"x"),y=num(r,"y"),w=num(r,"width"),h=num(r,"height");
            // Only explicit printed blank lines; never invent a field next to arbitrary text.
            double start=x+w*((double)m.start(2)/t.length()),end=x+w;
            if(end-start<.025||h<.006)continue;
            ProRulesV65.maskPixels(start,y,end-start,h,1000,1000);
            Map<String,Object> f=new LinkedHashMap<>();f.put("name",(page+1)+": "+m.group(1).trim()+" ["+(out.size()+1)+"]");f.put("kind","text");f.put("options",Collections.emptyList());f.put("value","");f.put("candidate",true);f.put("page",page);f.put("x",start);f.put("y",y);f.put("w",end-start);f.put("h",h);out.add(f);
            if(out.size()>=100)break;
        }catch(RuntimeException ignored){}
        return out;
    }

    /** Straight dark rules in a rendered form: candidates, not assertions. */
    public static List<Map<String,Object>> ruledFieldsV672(int[] pixels,int w,int h,int page){
        List<Map<String,Object>> out=new ArrayList<>();
        if(w<80||h<80||pixels==null||(long)w*h!=pixels.length)return out;
        int min=Math.max(25,w/13), max=(int)(w*.75);
        int lastY=-100,lastX=-100,lastEnd=-100;
        for(int y=Math.max(12,h/30);y<h-h/30;y++){
            for(int x=w/30;x<w-w/30;){
                if(!darkV672(pixels[y*w+x])){x++;continue;}
                int start=x;
                while(x<w-w/30&&darkV672(pixels[y*w+x]))x++;
                int len=x-start;
                if(len<min||len>max)continue;
                if(y-lastY<Math.max(4,h/180)&&Math.abs(start-lastX)<w/50&&Math.abs(x-lastEnd)<w/50)continue;
                int above=Math.max(8,h/40);if(y-above<0)continue;
                int ink=0,total=0;
                for(int yy=y-above;yy<y-3;yy+=2)for(int xx=start+3;xx<x-3;xx+=3){
                    total++;if(darkV672(pixels[yy*w+xx]))ink++;
                }
                if(total==0||ink>total*.035)continue;
                Map<String,Object> f=new LinkedHashMap<>();
                f.put("name",(page+1)+": field "+(out.size()+1));f.put("kind","text");f.put("value","");f.put("options",Collections.emptyList());f.put("candidate",true);f.put("page",page);
                f.put("x",(double)start/w);f.put("y",(double)(y-above)/h);f.put("w",(double)len/w);f.put("h",(double)above/h);
                out.add(f);lastY=y;lastX=start;lastEnd=x;
                if(out.size()>=60)return out;
            }
        }
        return out;
    }
    /** Bounded scan for empty rectangular fields and checkboxes, not filled boxes. */
    public static List<Map<String,Object>> boxFieldsV673(int[] px,int w,int h,int page){
        List<Map<String,Object>> out=new ArrayList<>();
        if(px==null||w<80||h<80||(long)w*h!=px.length)return out;
        int min=Math.max(8,w/125),max=Math.max(min+1,w*3/4),minH=Math.max(7,h/180),maxH=h/7;
        for(int y=2;y<h-minH-2;y++){
            for(int x=2;x<w-2;){
                if(!darkV672(px[y*w+x])){x++;continue;}
                int left=x;
                while(x<w-2&&darkV672(px[y*w+x]))x++;
                int width=x-left;
                if(width<min||width>max)continue;
                int right=x-1, bottom=-1,side=0;
                for(int yy=y+1;yy<Math.min(h-2,y+maxH);yy++){
                    boolean sides=darkV672(px[yy*w+left])&&darkV672(px[yy*w+right]);
                    if(sides)side++;
                    if(yy-y>=minH&&sides){
                        int ink=0;
                        for(int xx=left;xx<=right;xx+=Math.max(1,width/30))if(darkV672(px[yy*w+xx]))ink++;
                        int expected=(width-1)/Math.max(1,width/30)+1;
                        if(ink>=expected*.9&&side>=(yy-y)*.85){bottom=yy;break;}
                    }
                    if(yy-y-side>Math.max(3,(yy-y)/5))break;
                }
                if(bottom<0)continue;
                int bh=bottom-y,inside=0,ink=0;
                for(int yy=y+2;yy<bottom-1;yy+=2)for(int xx=left+2;xx<right-1;xx+=2){inside++;if(darkV672(px[yy*w+xx]))ink++;}
                if(inside<4||ink>inside*.035)continue;
                boolean check=(double)width/bh>=.7&&(double)width/bh<=1.4&&width<=w*.055&&bh<=h*.055;
                if(!check&&width<bh*1.6)continue;
                boolean duplicate=false;
                for(Map<String,Object> f:out){if(Math.abs((Double)f.get("x")-(double)left/w)<.013&&Math.abs((Double)f.get("y")-(double)y/h)<.013){duplicate=true;break;}}
                if(duplicate)continue;
                Map<String,Object> f=new LinkedHashMap<>();
                f.put("name",(page+1)+": "+(check?"☐ ":"▭ ")+(out.size()+1));
                f.put("kind",check?"checkCandidate":"text");f.put("options",check?Arrays.asList("Off","On"):Collections.emptyList());f.put("value",check?"Off":"");f.put("candidate",true);f.put("page",page);
                f.put("x",(double)left/w);f.put("y",(double)y/h);f.put("w",(double)width/w);f.put("h",(double)(bh+1)/h);out.add(f);
                if(out.size()>=60)return out;
            }
        }
        return out;
    }
    /** Relative-contrast line detection for pale gray printed fields. */
    public static List<Map<String,Object>> contrastFieldsV683(int[] p,int w,int h,int page){
        List<Map<String,Object>> out=new ArrayList<>();
        if(p==null||w<80||h<80||(long)w*h!=p.length)return out;
        int offset=Math.max(3,Math.min(10,h/180)),min=Math.max(24,w/12);
        byte[] gray=new byte[p.length];
        for(int i=0;i<p.length;i++){int c=p[i];gray[i]=(byte)((((c>>16)&255)*30+((c>>8)&255)*59+(c&255)*11)/100);}
        for(int y=offset+Math.max(8,h/40);y<h-offset;y++){
            int start=-1,end=-1,gap=0;
            for(int x=2;x<w-1;x++){
                int v=gray[y*w+x]&255;
                boolean line=x<w-2&&v<=235&&Math.min(gray[(y-offset)*w+x]&255,gray[(y+offset)*w+x]&255)-v>=16;
                if(line){if(start<0)start=x;end=x;gap=0;continue;}
                if(start<0||(++gap<=2&&x<w-2))continue;
                int left=start,right=end+1;start=-1;
                if(right-left<min||right-left>w*.75)continue;
                double nx=(double)left/w,ny=(double)(y-Math.max(8,h/40))/h;
                double nw=(double)(right-left)/w,nh=(double)Math.max(8,h/40)/h;
                boolean duplicate=false;
                for(Map<String,Object> f:out)if(Math.abs(num(f,"x")-nx)<.012&&Math.abs(num(f,"y")-ny)<.009&&Math.abs(num(f,"w")-nw)<.02){duplicate=true;break;}
                if(duplicate)continue;
                Map<String,Object> f=new LinkedHashMap<>();
                f.put("name","pale/"+page+"/"+out.size());f.put("kind","text");f.put("value","");f.put("options",Collections.emptyList());f.put("candidate",true);f.put("page",page);
                f.put("x",nx);f.put("y",ny);f.put("w",nw);f.put("h",nh);out.add(f);
                if(out.size()>=100)return out;
            }
        }
        return out;
    }
    /** Screen visual candidates against text and require a nearby printed
     * label for inferred rules/boxes. Do not equate every empty table cell
     * with a writable form field. */
    public static List<Map<String,Object>> validatedFormV683(List<Map<String,Object>> explicit,List<Map<String,Object>> boxes,List<Map<String,Object>> rules,List<? extends Map<String,?>> words,int page){
        List<Map<String,Object>> out=new ArrayList<>();
        List<Map<String,Object>> all=new ArrayList<>(explicit);all.addAll(boxes);all.addAll(rules);
        for(Map<String,Object> f:all){
            double x=num(f,"x"),y=num(f,"y"),w=num(f,"w"),h=num(f,"h");
            if(w<=0||h<=0||x<0||y<0||x+w>1.001||y+h>1.001)continue;
            boolean marker=explicit.contains(f),check="checkCandidate".equals(f.get("kind"));
            String label="";double best=Double.MAX_VALUE;boolean occupied=false;
            for(Map<String,?> t:words)try{
                double tx=num(t,"x"),ty=num(t,"y"),tw=num(t,"width"),th=num(t,"height");
                String value=Objects.toString(t.get("text"),"").trim();
                if(value.isEmpty()||tw<=0||th<=0)continue;
                double iw=Math.max(0,Math.min(x+w,tx+tw)-Math.max(x,tx)),ih=Math.max(0,Math.min(y+h,ty+th)-Math.max(y,ty));
                if(iw*ih>Math.min(w*h,tw*th)*.30&&!marker){occupied=true;break;}
                double gap=x-(tx+tw);
                if(check&&tx>=x+w-.005)gap=tx-(x+w);
                double dy=Math.abs(y+h/2-ty-th/2);
                if(gap>=-.012&&gap<.17&&dy<Math.max(.018,Math.max(h,th)*.65)&&dy+gap<best){best=dy+gap;label=value;}
                double above=y-(ty+th);
                if(!check&&above>=-.008&&above<.03&&tx>=x-.04&&tx<x+w&&above+.045<best){best=above+.045;label=value;}
            }catch(RuntimeException ignored){}
            if(occupied||(!marker&&label.isEmpty()))continue;
            boolean duplicate=false;
            for(Map<String,Object> o:out){
                double ox=num(o,"x"),oy=num(o,"y"),ow=num(o,"w"),oh=num(o,"h");
                double overlap=Math.max(0,Math.min(x+w,ox+ow)-Math.max(x,ox))*Math.max(0,Math.min(y+h,oy+oh)-Math.max(y,oy));
                if(overlap>Math.min(w*h,ow*oh)*.5){duplicate=true;break;}
            }
            if(duplicate)continue;
            Map<String,Object> item=new LinkedHashMap<>(f);
            if(!label.isEmpty())item.put("label",label);
            item.put("name","visual/"+page+"/"+out.size());
            out.add(item);if(out.size()>=100)break;
        }
        return out;
    }
    /** Check receipt arithmetic independently of merchant and OCR voting. */
    public static List<String> receiptWarningsV673(Map<String,?> receipt){
        List<String> warnings=new ArrayList<>();
        BigDecimal total=amount(Objects.toString(receipt.get("total"),""));
        BigDecimal net=amount(Objects.toString(receipt.get("net"),""));
        BigDecimal tax=amount(Objects.toString(receipt.get("tax"),""));
        if(total==null)warnings.add("totalMissing");
        if(Objects.toString(receipt.get("seller"),"").trim().isEmpty())warnings.add("sellerMissing");
        if(Objects.toString(receipt.get("date"),"").trim().isEmpty())warnings.add("dateMissing");
        if(total!=null&&net!=null&&tax!=null&&net.add(tax).subtract(total).abs().compareTo(new BigDecimal("0.02"))>0)warnings.add("taxMismatch");
        Object items=receipt.get("items");
        if(items instanceof List && !((List<?>)items).isEmpty()){
            BigDecimal sum=BigDecimal.ZERO;int valid=0;
            for(Object item:(List<?>)items)if(item instanceof Map){
                BigDecimal value=amount(Objects.toString(((Map<?,?>)item).get("amount"),""));
                if(value!=null){sum=sum.add(value);valid++;}
            }
            if(total!=null&&valid>0&&sum.subtract(total).abs().compareTo(new BigDecimal("0.02"))>0)warnings.add("itemsMismatch");
        }
        return warnings;
    }
    private static boolean darkV672(int px){
        return (((px>>16)&255)*299+((px>>8)&255)*587+(px&255)*114)<110000;
    }
}
