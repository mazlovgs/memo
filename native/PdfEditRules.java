/** Geometry and input constraints shared with the Android PDF editor. */
public final class PdfEditRules {
    private PdfEditRules() {}
    public static float[] placement(float w,float h,float aspect,int x,int y,int width) {
        if(!Float.isFinite(w)||!Float.isFinite(h)||!Float.isFinite(aspect)||w<=0||h<=0||aspect<=0
            ||x<0||x>100||y<0||y>100||width<5||width>90)
            throw new IllegalArgumentException("İmza konumu veya boyutu geçersiz.");
        float iw=Math.min(w*width/100f,h*aspect*.95f),ih=iw/aspect;
        return new float[]{(w-iw)*x/100f,(h-ih)*(100-y)/100f,iw,ih};
    }
    public static float adjustment(float original,float replacement) {
        if(!Float.isFinite(original)||!Float.isFinite(replacement)||original<=0||replacement<0||replacement>original+.01f)
            throw new IllegalArgumentException("Yeni yazı eski alana sığmıyor. Daha kısa bir metin girin.");
        return replacement-original;
    }
    // Fit a single PDF text-show operation without changing its baseline or
    // font height. Restore prior horizontal scaling after the operation.
    // TJ adjustment preserves the original advance of subsequent text.
    public static float[] fitV600(float original,float replacement,boolean allowFit,float horizontal) {
        if(!Float.isFinite(horizontal)||horizontal<=0||horizontal>1000)
            throw new IllegalArgumentException("Metin ölçeği desteklenmiyor.");
        if(replacement<=original+.01f||!allowFit)
            return new float[]{horizontal,adjustment(original,replacement)};
        if(!Float.isFinite(original)||!Float.isFinite(replacement)||original<=0||replacement<=0)
            throw new IllegalArgumentException("Geçersiz metin ölçüsü.");
        float ratio=original/replacement;
        if(ratio<.65f)throw new IllegalArgumentException("Metin çok uzun. Kısaltın veya yeni metin kutusu ekleyin.");
        return new float[]{horizontal*ratio,0f};
    }
    /** Proportional font fitting with a readable lower bound. */
    public static float autoSizeV672(float original,float replacement,float requested,float fontSize,boolean enabled) {
        if(!Float.isFinite(original)||!Float.isFinite(replacement)||!Float.isFinite(requested)||!Float.isFinite(fontSize)
            ||original<=0||replacement<0||requested<=0||fontSize<=0)throw new IllegalArgumentException("Invalid text geometry");
        if(!enabled||replacement==0||replacement*requested<=original)return requested;
        float factor=Math.min(requested,original/replacement);
        return Math.max(Math.min(requested,3f/fontSize),factor);
    }
    public static void password(String p) {
        if(p==null||p.trim().isEmpty()||p.length()<8||p.getBytes(java.nio.charset.StandardCharsets.UTF_8).length>127)
            throw new IllegalArgumentException("Parola en az 8 karakter ve en fazla 127 UTF-8 bayt olmalı.");
    }
}
