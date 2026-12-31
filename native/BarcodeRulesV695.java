import java.nio.ByteBuffer;
/** Offline frame and retail checksum validation; never handles network actions. */
public final class BarcodeRulesV695 {
    private BarcodeRulesV695(){}
    public static boolean valid(String value,String format){
        if(value==null||value.isEmpty()||value.length()>8192||format==null)return false;
        int n=switch(format){case "EAN_13"->13;case "EAN_8","UPC_E"->8;case "UPC_A"->12;default->-1;};
        if(n<0)return !format.equals("ITF")||value.matches("[0-9]{2,80}")&&value.length()%2==0;
        if(value.length()!=n||!value.matches("[0-9]+"))return false;
        if(!format.equals("UPC_E"))return checksum(value);
        char ns=value.charAt(0),last=value.charAt(6);
        if(ns!='0'&&ns!='1')return false;
        String m=value.substring(1,6),end=value.substring(7);
        String expanded=switch(last){
            case '0','1','2'->ns+m.substring(0,2)+last+"0000"+m.substring(2)+end;
            case '3'->ns+m.substring(0,3)+"00000"+m.substring(3)+end;
            case '4'->ns+m.substring(0,4)+"00000"+m.substring(4)+end;
            default->ns+m+"0000"+last+end;
        };
        return checksum(expanded);
    }
    /** Prefer matrix codes over incidental linear patterns; require two consecutive
     * sampled frames for linear codes, including checksummed retail formats. */
    public static final class Confirmation {
        private java.util.Map<String,String> previous=java.util.Map.of();
        public void reset(){previous=java.util.Map.of();}
        public java.util.Map<String,String> accept(java.util.Map<String,String> input){
            var valid=new java.util.LinkedHashMap<String,String>();
            for(var e:input.entrySet())if(BarcodeRulesV695.valid(e.getKey(),e.getValue()))valid.put(e.getKey(),e.getValue());
            for(var e:valid.entrySet())if(java.util.Set.of("QR_CODE","DATA_MATRIX","AZTEC","PDF_417").contains(e.getValue())){reset();return java.util.Map.of(e.getKey(),e.getValue());}
            for(var e:valid.entrySet())if(e.getValue().equals(previous.get(e.getKey()))){reset();return java.util.Map.of(e.getKey(),e.getValue());}
            previous=valid;return java.util.Map.of();
        }
    }
    /** Keep a successful result through empty frames, while allowing a different
     * confirmed code to replace it. Epoch/reset is owned by the camera bridge.
     * A recent matrix code cannot be replaced by an incidental linear pattern. */
    public static final class LiveSelectionV697 {
        private java.util.Map<String,String> selected=java.util.Map.of();
        private long lastMatrix=-1;
        private static boolean matrix(java.util.Map<String,String> codes){return codes.values().stream().anyMatch(f->java.util.Set.of("QR_CODE","DATA_MATRIX","AZTEC","PDF_417").contains(f));}
        public void reset(java.util.Map<String,String> current){selected=java.util.Map.copyOf(current);lastMatrix=-1;}
        public java.util.Map<String,String> update(java.util.Map<String,String> confirmed,long now){
            if(confirmed.isEmpty())return selected;
            if(matrix(confirmed)){lastMatrix=now;selected=java.util.Map.copyOf(confirmed);return selected;}
            if(matrix(selected)&&lastMatrix>=0&&now>=lastMatrix&&now-lastMatrix<1000L)return selected;
            selected=java.util.Map.copyOf(confirmed);return selected;
        }
    }
    private static boolean checksum(String v){
        int sum=0,m=3;for(int i=v.length()-2;i>=0;i--){sum+=(v.charAt(i)-'0')*m;m=4-m;}
        return (10-sum%10)%10==v.charAt(v.length()-1)-'0';
    }
    /** Copy only actual luminance bytes; honor padded rows/pixel stride. The
     * independent neutral chroma buffer is valid NV21 even after proxy close. */
    public static byte[] nv21(ByteBuffer input,int stride,int pixelStride,int sourceW,int sourceH,int step,int w,int h){
        if(input==null||stride<=0||pixelStride<=0||step<=0||w<2||h<2||w%2!=0||h%2!=0||w*(long)step>sourceW||h*(long)step>sourceH||(long)w*h>5_000_000)throw new IllegalArgumentException("Invalid frame");
        int base=input.position();
        long last=(long)base+(long)(h-1)*step*stride+(long)(w-1)*step*pixelStride;
        if(last>=input.limit())throw new IllegalArgumentException("Incomplete plane");
        byte[] out=new byte[w*h*3/2];java.util.Arrays.fill(out,w*h,out.length,(byte)128);
        for(int y=0;y<h;y++)for(int x=0;x<w;x++)out[y*w+x]=input.get(base+y*step*stride+x*step*pixelStride);
        return out;
    }
}
