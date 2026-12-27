import android.content.Context
import android.graphics.BitmapFactory
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.contentstream.operator.Operator
import com.tom_roush.pdfbox.cos.COSArray
import com.tom_roush.pdfbox.cos.COSFloat
import com.tom_roush.pdfbox.cos.COSName
import com.tom_roush.pdfbox.cos.COSNumber
import com.tom_roush.pdfbox.cos.COSString
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import com.tom_roush.pdfbox.pdfparser.PDFStreamParser
import com.tom_roush.pdfbox.pdfwriter.ContentStreamWriter
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.common.PDStream
import com.tom_roush.pdfbox.pdmodel.encryption.InvalidPasswordException
import com.tom_roush.pdfbox.pdmodel.encryption.AccessPermission
import com.tom_roush.pdfbox.pdmodel.encryption.StandardProtectionPolicy
import com.tom_roush.pdfbox.pdmodel.font.PDFont
import com.tom_roush.pdfbox.pdmodel.font.PDType0Font
import com.tom_roush.pdfbox.pdmodel.font.PDType1Font
import com.tom_roush.pdfbox.pdmodel.graphics.image.LosslessFactory
import com.tom_roush.pdfbox.pdmodel.graphics.image.PDImageXObject
import com.tom_roush.pdfbox.util.Matrix
import com.tom_roush.pdfbox.pdmodel.graphics.state.PDExtendedGraphicsState
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.ArrayDeque
import java.util.UUID
import kotlin.math.*

class PdfToolsV44(private val context: Context, private val decodeImage: (String, Int) -> android.graphics.Bitmap) {
    private fun Map<*, *>.str(k:String,d:String="")=this[k] as? String ?: d
    private fun Map<*, *>.num(k:String,d:Int)=(this[k] as? Number)?.toInt() ?: d
    private fun memory()=MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)
    private fun font(doc:PDDocument):PDType0Font {
        val file=listOf("/system/fonts/Roboto-Regular.ttf","/system/fonts/NotoSans-Regular.ttf",
            "/system/fonts/Roboto-Regular.otf").map(::File).firstOrNull{it.isFile}
            ?: error("Türkçe destekli yazı tipi bulunamadı.")
        return PDType0Font.load(doc,file)
    }
    private fun pageSize(page:PDPage):FloatArray {
        val box=page.cropBox
        val r=PdfDisplayGeometry.rotation(page.rotation)
        return if(r%180==0)floatArrayOf(box.width,box.height)else floatArrayOf(box.height,box.width)
    }
    private fun visualStream(doc:PDDocument,page:PDPage,action:(PDPageContentStream)->Unit) {
        val b=page.cropBox
        val m=PdfDisplayGeometry.matrix(b.lowerLeftX,b.lowerLeftY,b.width,b.height,page.rotation)
        PDPageContentStream(doc,page,PDPageContentStream.AppendMode.APPEND,true,true).use { cs ->
            cs.saveGraphicsState()
            cs.transform(Matrix(m[0],m[1],m[2],m[3],m[4],m[5]))
            action(cs)
            cs.restoreGraphicsState()
        }
    }
    private fun objectTransform(cs:PDPageContentStream,pose:FloatArray,pageH:Float,angle:Double){
        val r=Math.toRadians(angle)
        val c=cos(r).toFloat();val sn=sin(r).toFloat()
        cs.transform(Matrix(c,-sn,sn,c,pose[0],pageH-pose[1]))
    }
    private fun color(cs:PDPageContentStream,c:Int){
        cs.setNonStrokingColor(((c shr 16) and 255)/255f,((c shr 8) and 255)/255f,(c and 255)/255f)
    }
    private fun signature(doc:PDDocument,args:Map<*,*>,preview:Int?) {
        val entries=args["placements"] as? List<*> ?: emptyList<Any>()
        require(entries.isNotEmpty()) {"En az bir sayfaya imza yerleştirin."}
        val images=mutableMapOf<String,PDImageXObject>()
        val moves=entries.filterIsInstance<Map<*,*>>().filter{it["kind"]=="moveImageV598"}.groupBy{it.num("page",-1)}
        for((idx,edits) in moves){
            require(idx in 0 until doc.numberOfPages)
            if(preview==null||preview==idx)moveImagesV598(doc,doc.getPage(idx),edits)
        }
        for(raw in entries) {
            val entry=raw as? Map<*,*> ?: error("İmza bilgisi geçersiz.")
            val idx=entry.num("page",-1)
            require(idx in 0 until doc.numberOfPages) {"Sayfa numarası geçersiz."}
            if(preview!=null && preview!=idx)continue
            val path=entry.str("image")
            val image=images.getOrPut(path) {
                val file=File(path);require(file.isFile) {"İmza görseli bulunamadı."}
                val bounds=BitmapFactory.Options().apply{inJustDecodeBounds=true}
                BitmapFactory.decodeFile(path,bounds)
                require(bounds.outWidth>0&&bounds.outHeight>0) {"İmza okunamadı."}
                var sample=1
                while(max(bounds.outWidth,bounds.outHeight)/sample>1600)sample*=2
                val bmp=BitmapFactory.decodeFile(path,BitmapFactory.Options().apply{inSampleSize=sample}) ?: error("İmza okunamadı.")
                try{LosslessFactory.createFromImage(doc,bmp)}finally{bmp.recycle()}
            }
            val page=doc.getPage(idx);val size=pageSize(page)
            val pos=PdfEditRules.placement(size[0],size[1],image.width.toFloat()/image.height,
                entry.num("x",75),entry.num("y",85),entry.num("width",28))
            visualStream(doc,page){it.drawImage(image,pos[0],pos[1],pos[2],pos[3])}
        }
    }
    private fun addText(doc:PDDocument,page:PDPage,args:Map<*,*>) {
        val text=args.str("text").trim()
        require(text.isNotBlank()&&text.length<=4000) {"1–4000 karakter metin girin."}
        val lines=text.lines()
        val f=font(doc)
        val fs=args.num("size",14).coerceIn(8,72).toFloat()
        val size=pageSize(page)
        val x=size[0]*args.num("x",10).coerceIn(0,95)/100f
        val y=size[1]*(100-args.num("y",10).coerceIn(0,95))/100f-fs
        require(y-(lines.size-1)*fs*1.25f>=0 && lines.all{x+f.getStringWidth(it)/1000f*fs<=size[0]}) {"Yazı sayfaya sığmıyor."}
        visualStream(doc,page){cs->
            val c=args.num("color",0x000000)
            cs.setNonStrokingColor(((c shr 16) and 255)/255f,((c shr 8) and 255)/255f,(c and 255)/255f)
            cs.beginText();cs.setFont(f,fs);cs.newLineAtOffset(x,y)
            lines.forEachIndexed{i,line->if(i>0)cs.newLineAtOffset(0f,-fs*1.25f);cs.showText(line)}
            cs.endText()
        }
    }
    /** Native text geometry from PDF glyph positions, not OCR pixels.
     * Rotated or displaced crop boxes fall back to OCR rather than misaligning.
     */
    fun nativeTextV598(path:String,index:Int):List<Map<String,Any>> {
        PDFBoxResourceLoader.init(context.applicationContext)
        require(File(path).isFile)
        PDDocument.load(File(path),"",memory()).use { doc ->
            require(index in 0 until doc.numberOfPages)
            val page=doc.getPage(index);val b=page.cropBox
            if(page.rotation%360!=0||abs(b.lowerLeftX)>.01f||abs(b.lowerLeftY)>.01f)return emptyList()
            val out=mutableListOf<Map<String,Any>>()
            val stripper=object:com.tom_roush.pdfbox.text.PDFTextStripper(){
                override fun writeString(text:String,positions:MutableList<com.tom_roush.pdfbox.text.TextPosition>){
                    if(text.isBlank()||text.length>300||positions.isEmpty()||out.size>=600)return
                    if(positions.any{abs(it.dir)>0.01f})return
                    val left=positions.minOf{it.xDirAdj}.coerceIn(0f,b.width)
                    val right=positions.maxOf{it.xDirAdj+it.widthDirAdj}.coerceIn(left,b.width)
                    val top=positions.minOf{it.yDirAdj-it.heightDir}.coerceIn(0f,b.height)
                    val bottom=positions.maxOf{it.yDirAdj+it.heightDir*.25f}.coerceIn(top,b.height)
                    if(right-left<=.1f||bottom-top<=.1f)return
                    out.add(mapOf("text" to text,"native" to true,
                        "x" to (left/b.width).toDouble(),"y" to (top/b.height).toDouble(),
                        "width" to ((right-left)/b.width).toDouble(),"height" to ((bottom-top)/b.height).toDouble()))
                }
            }
            stripper.startPage=index+1;stripper.endPage=index+1;stripper.sortByPosition=true
            stripper.getText(doc)
            return out
        }
    }

    private fun imageTokensV598(page:PDPage):MutableList<Any> {
        val bytes=ByteArrayOutputStream()
        page.contents?.use { input ->
            val chunk=ByteArray(8192)
            while(true){val n=input.read(chunk);if(n<0)break;require(bytes.size()+n<=16*1024*1024);bytes.write(chunk,0,n)}
        }
        val parser=PDFStreamParser(bytes.toByteArray());parser.parse()
        return parser.tokens.toMutableList()
    }
    /** Only independent, axis-aligned image XObjects with their own q/cm/Do/Q.
     * Nested forms, rotated, clipped and shared transformation contexts are
     * deliberately unsupported. Never paint a white box over the old image.
     */
    private fun imageRegionsV598(page:PDPage,tokens:List<Any>):List<Map<String,Any>> {
        val b=page.cropBox
        if(page.rotation%360!=0||abs(b.lowerLeftX)>.01f||abs(b.lowerLeftY)>.01f)return emptyList()
        val out=mutableListOf<Map<String,Any>>()
        var depth=0;var baseTransform=false
        for(i in tokens.indices){
            when((tokens[i] as? Operator)?.name){
                "q"->depth++
                "Q"->depth--
                "cm","W","W*"->if(depth==0)baseTransform=true
                "Do"->{
                    if(baseTransform||depth!=1||i<9||(tokens[i-9] as? Operator)?.name!="q"||
                        (tokens[i-2] as? Operator)?.name!="cm"||(tokens.getOrNull(i+1) as? Operator)?.name!="Q")continue
                    val name=tokens[i-1] as? COSName?:continue
                    if(page.resources?.getXObject(name) !is PDImageXObject)continue
                    val m=(i-8..i-3).map{(tokens[it] as? COSNumber)?.floatValue()?:Float.NaN}
                    if(m.any{!it.isFinite()}||m[0]<=0||m[3]<=0||abs(m[1])>.001f||abs(m[2])>.001f)continue
                    val x=m[4]/b.width;val y=1f-(m[5]+m[3])/b.height
                    val w=m[0]/b.width;val h=m[3]/b.height
                    if(x<0||y<0||x+w>1.00001f||y+h>1.00001f||w<.02f||h<.02f)continue
                    out.add(mapOf("imageOp" to i,"imageName" to name.name,"text" to "Görsel",
                        "x" to x.toDouble(),"y" to y.toDouble(),"width" to w.toDouble(),"height" to h.toDouble()))
                    if(out.size>=100)break
                }
            }
        }
        return out
    }
    fun nativeImagesV598(path:String,index:Int):List<Map<String,Any>> {
        PDFBoxResourceLoader.init(context.applicationContext)
        PDDocument.load(File(path),"",memory()).use { doc ->
            require(index in 0 until doc.numberOfPages)
            val page=doc.getPage(index)
            return imageRegionsV598(page,imageTokensV598(page))
        }
    }
    private fun moveImagesV598(doc:PDDocument,page:PDPage,edits:List<Map<*,*>>) {
        val tokens=imageTokensV598(page);val candidates=imageRegionsV598(page,tokens)
        val seen=mutableSetOf<Int>();val b=page.cropBox
        for(e in edits){
            val i=e.num("imageOp",-1)
            require(seen.add(i))
            val old=candidates.singleOrNull{it["imageOp"]==i&&it["imageName"]==e["imageName"]}
                ?:error("Görsel bağımsız düzenlenebilir PDF nesnesi değil.")
            val box=PdfCanvasRulesV49.rectangle(b.width,b.height,e["x"],e["y"],e["width"],e["height"])
            val ratio=(old["width"] as Number).toDouble()/(old["height"] as Number).toDouble()
            require(abs((box[2]/b.width)/(box[3]/b.height)-ratio)<.03){"Görsel en-boy oranı korunmalı."}
            tokens[i-8]=COSFloat(box[2]);tokens[i-5]=COSFloat(box[3])
            tokens[i-4]=COSFloat(box[0]);tokens[i-3]=COSFloat(b.height-box[1]-box[3])
        }
        val stream=PDStream(doc)
        stream.createOutputStream(COSName.FLATE_DECODE).use{ContentStreamWriter(it).writeTokens(tokens)}
        page.setContents(stream)
    }

    /** Canvas positions are top-left fractions of the displayed crop box.
     * Content is appended as native PDF text/images, never a screenshot of the PDF. */
    private fun canvas(doc:PDDocument,args:Map<*,*>,preview:Int?) {
        val entries=args["canvas"] as? List<*> ?: error("Düzenleme bilgisi yok.")
        require(entries.isNotEmpty() && entries.size<=200) {"1–200 düzenleme ekleyin."}
        val fontCache=mutableMapOf<String,PDType0Font>()
        val images=mutableMapOf<String,PDImageXObject>()
        val moves=entries.filterIsInstance<Map<*,*>>().filter{it["kind"]=="moveImageV598"}.groupBy{it.num("page",-1)}
        for((idx,edits) in moves){
            require(idx in 0 until doc.numberOfPages)
            if(preview==null||preview==idx)moveImagesV598(doc,doc.getPage(idx),edits)
        }
        for(raw in entries) {
            val e=raw as? Map<*,*> ?: error("Geçersiz düzenleme.")
            val idx=e.num("page",-1)
            require(idx in 0 until doc.numberOfPages) {"Geçersiz sayfa."}
            if(preview!=null && preview!=idx)continue
            val page=doc.getPage(idx); val size=pageSize(page)
            val w=size[0]; val h=size[1]
            val kind=e.str("kind")
            if(kind=="moveImageV598")continue
            if(kind=="replace") { replaceText(doc,page,e); continue }
            val x=PdfCanvasRulesV48.fraction(e["x"],0.1)*w
            val top=PdfCanvasRulesV48.fraction(e["y"],0.1)*h
            when(kind) {
                "ink","highlight","box" -> {
                    val rawPoints=e["points"] as? List<*> ?: error("Geçersiz çizim.")
                    require(rawPoints.size in 2..512) {"Geçersiz çizim."}
                    val points=rawPoints.map { raw ->
                        val xy=raw as? List<*> ?: error("Geçersiz çizim.")
                        require(xy.size==2)
                        val px=(xy[0] as? Number)?.toFloat() ?: error("Geçersiz çizim.")
                        val py=(xy[1] as? Number)?.toFloat() ?: error("Geçersiz çizim.")
                        require(px.isFinite()&&py.isFinite()&&px in 0f..1f&&py in 0f..1f)
                        floatArrayOf(px*w,h-py*h)
                    }
                    val c=e.num("color",0x1565c0)
                    visualStream(doc,page){cs->
                        cs.setStrokingColor(((c shr 16) and 255)/255f,((c shr 8) and 255)/255f,(c and 255)/255f)
                        val thickness=(e["stroke"] as? Number)?.toFloat()?.takeIf{it.isFinite()}?.coerceIn(.001f,.02f) ?: .003f
                        cs.setLineWidth((w*thickness).coerceAtLeast(.4f))
                        cs.setLineCapStyle(1);cs.setLineJoinStyle(1)
                        if(kind=="ink"){
                            cs.moveTo(points.first()[0],points.first()[1])
                            points.drop(1).forEach{cs.lineTo(it[0],it[1])}
                            cs.stroke()
                        }else{
                            val a=points.first();val b=points.last()
                            if(kind=="highlight"){
                                val state=PDExtendedGraphicsState()
                                state.setNonStrokingAlphaConstant(.28f)
                                cs.setGraphicsStateParameters(state);color(cs,c)
                            }
                            cs.addRect(min(a[0],b[0]),min(a[1],b[1]),abs(a[0]-b[0]),abs(a[1]-b[1]))
                            if(kind=="highlight")cs.fill() else cs.stroke()
                        }
                    }
                }
                "text" -> {
                    val text=e.str("text").trim()
                    require(text.isNotBlank() && text.length<=1000 && !text.contains('\u0000')){"Geçersiz metin."}
                    val f=fontCache.getOrPut("regular"){font(doc)}
                    val fs=(PdfCanvasRulesV48.fraction(e["scale"],0.035)*w).toFloat().coerceIn(4f,144f)
                    val lines=text.lines()
                    val tw=lines.maxOf{f.getStringWidth(it)/1000f*fs}.coerceAtLeast(.1f)
                    val th=fs*(1.25f*lines.size)
                    val angle=PdfCanvasRulesV49.angle(e["angle"])
                    val pose=PdfCanvasRulesV49.pose(w,h,x.toFloat(),top.toFloat(),tw,th,angle)
                    val fitted=fs*pose[2]
                    visualStream(doc,page){cs->
                        objectTransform(cs,pose,h,angle)
                        color(cs,e.num("color",0x111111))
                        cs.beginText();cs.setFont(f,fitted);cs.newLineAtOffset(-tw*pose[2]/2,th*pose[2]/2-fitted)
                        lines.forEachIndexed{i,line->if(i>0)cs.newLineAtOffset(0f,-fitted*1.25f);cs.showText(line)}
                        cs.endText()
                    }
                }
                "ocrReplace" -> {
                    // Visual patch, NOT deletion/redaction of source content.
                    val box=PdfCanvasRulesV49.rectangle(w,h,e["x"],e["y"],e["width"],e["height"])
                    val text=e.str("text").trim()
                    require(text.length<=500&&!text.contains('\u0000')&&!text.contains('\n')){"Geçersiz OCR metni."}
                    val f=fontCache.getOrPut("regular"){font(doc)}
                    val widthAtOne=if(text.isEmpty())1f else (f.getStringWidth(text)/1000f).coerceAtLeast(.1f)
                    val multiplier=(e["fontFactor"] as? Number)?.toFloat()?.coerceIn(.50f,1.05f)?:.78f
                    val fs=(box[3]*multiplier).coerceAtLeast(.1f)
                    require(text.isEmpty()||widthAtOne*fs<=box[2]*.96f){"Metin kutuya sığmıyor. Yazı boyutunu azaltın veya daha kısa metin kullanın."}
                    visualStream(doc,page){cs->
                        color(cs,e.num("background",0xffffff))
                        cs.addRect(box[0],h-box[1]-box[3],box[2],box[3]);cs.fill()
                        if(text.isNotEmpty()){
                            color(cs,e.num("color",0x111111))
                            cs.beginText();cs.setFont(f,fs)
                            cs.newLineAtOffset(box[0]+box[2]*.02f,h-box[1]-box[3]*.82f)
                            cs.showText(text);cs.endText()
                        }
                    }
                }
                "image","signature" -> {
                    val path=e.str("image")
                    val image=images.getOrPut(path){
                        require(File(path).isFile) {"Görsel bulunamadı."}
                        val bitmap=decodeImage(path,1600)
                        try{LosslessFactory.createFromImage(doc,bitmap)}finally{bitmap.recycle()}
                    }
                    val dims=PdfCanvasRulesV48.imageSize(w,h,PdfCanvasRulesV48.fraction(e["scale"],0.3).toFloat(),image.width.toFloat()/image.height)
                    val angle=PdfCanvasRulesV49.angle(e["angle"])
                    val pose=PdfCanvasRulesV49.pose(w,h,x.toFloat(),top.toFloat(),dims[0],dims[1],angle)
                    val dw=dims[0]*pose[2];val dh=dims[1]*pose[2]
                    visualStream(doc,page){cs->
                        objectTransform(cs,pose,h,angle)
                        cs.drawImage(image,-dw/2,-dh/2,dw,dh)
                    }
                }
                else -> error("Geçersiz düzenleme türü.")
            }
        }
    }
    private data class TextState(val font:PDFont?=null,val charSpace:Float=0f,val wordSpace:Float=0f)
    private data class Decoded(val text:String,val width:Float)
    private fun decode(f:PDFont,bytes:ByteArray):Decoded? {
        val input=ByteArrayInputStream(bytes);val text=StringBuilder();var width=0f
        while(input.available()>0){
            val before=input.available();val code=f.readCode(input)
            if(input.available()>=before)return null
            val unicode=f.toUnicode(code)?:return null
            text.append(unicode);width+=f.getWidth(code)
        }
        return Decoded(text.toString(),width)
    }
    /** Replace a unique, complete simple text-showing operand. Do not mask old text,
     * substitute unknown encodings, resize other runs, or rewrite form XObjects. */
    private fun replaceText(doc:PDDocument,page:PDPage,args:Map<*,*>) {
        val before=args.str("find");val after=args.str("replacement")
        require(before.isNotBlank()&&before.length<=300&&after.length<=300&&!before.contains('\n')&&!after.contains('\n')&&before!=after) {"Tek satırlık farklı metinler girin."}
        val bytes=ByteArrayOutputStream()
        page.contents?.use{input->
            val b=ByteArray(8192)
            while(true){val n=input.read(b);if(n<0)break;require(bytes.size()+n<=16*1024*1024){"Sayfa içeriği metin değiştirme için çok büyük."};bytes.write(b,0,n)}
        }
        val parser=PDFStreamParser(bytes.toByteArray());parser.parse()
        val tokens=parser.tokens.toMutableList()
        var state=TextState();val stack=ArrayDeque<TextState>()
        var inText=false;var match=-1;var newOperand:COSArray?=null;var count=0
        for(i in tokens.indices){
            val op=tokens[i] as? Operator ?: continue
            when(op.name){
                "q"->stack.push(state)
                "Q"->state=if(stack.isEmpty())TextState() else stack.pop()
                "BT"->inText=true
                "ET"->inText=false
                "Tf"->{val name=tokens.getOrNull(i-2) as? COSName;state=state.copy(font=if(name!=null)page.resources?.getFont(name) else null)}
                "Tc"->state=state.copy(charSpace=(tokens.getOrNull(i-1) as? COSNumber)?.floatValue()?:Float.NaN)
                "Tw"->state=state.copy(wordSpace=(tokens.getOrNull(i-1) as? COSNumber)?.floatValue()?:Float.NaN)
                "BI","BDC"->error("Bu sayfanın özel içerik yapısı güvenli metin değiştirme için desteklenmiyor. Metin ekleme kullanılabilir.")
                "Tj","TJ"->{
                    if(!inText)continue
                    val f=state.font?:continue
                    val operand=tokens.getOrNull(i-1)
                    val strings=mutableListOf<COSString>()
                    var kern=0f
                    if(op.name=="Tj") { if(operand is COSString)strings.add(operand) }
                    else if(operand is COSArray){
                        var supported=true
                        for(j in 0 until operand.size())when(val part=operand.getObject(j)){
                            is COSString->strings.add(part)
                            is COSNumber->kern+=part.floatValue()
                            else->supported=false
                        }
                        if(!supported)continue
                    }
                    if(strings.isEmpty())continue
                    val decoded=strings.map{try{decode(f,it.bytes)}catch(_:Exception){null}}
                    if(decoded.any{it==null})continue
                    val oldText=decoded.joinToString(""){it!!.text}
                    if(oldText!=before)continue
                    count++
                    require(!f.isVertical&&state.charSpace==0f&&state.wordSpace==0f&&kern.isFinite()) {"Bu yazı yönü veya karakter aralığı desteklenmiyor."}
                    // Preserve the actual font resource, size, graphics color and position.
                    // Subset fonts can safely reuse only the already present encoded glyphs.
                    val subset=f.name.matches(Regex("^[A-Z]{6}\\+.*"))
                    val encoded=if(f.isEmbedded&&subset){
                        val glyphs=mutableMapOf<String,ByteArray>()
                        for(part in strings){
                            val input=ByteArrayInputStream(part.bytes)
                            while(input.available()>0){
                                val start=part.bytes.size-input.available()
                                val code=f.readCode(input)
                                val end=part.bytes.size-input.available()
                                require(end>start)
                                val unicode=f.toUnicode(code)?:continue
                                if(unicode.codePointCount(0,unicode.length)==1)glyphs[unicode]=part.bytes.copyOfRange(start,end)
                            }
                        }
                        val out=ByteArrayOutputStream()
                        var at=0
                        while(at<after.length){
                            val ch=String(Character.toChars(after.codePointAt(at)))
                            out.write(glyphs[ch]?:error("Gömülü yazı tipinde yeni karakter doğrulanamadı."))
                            at+=ch.length
                        }
                        out.toByteArray()
                    }else{
                        require(f is PDType1Font&&!f.isEmbedded || f is PDType0Font&&f.isEmbedded&&!subset) {"PDF yazı tipi desteklenmiyor."}
                        try{f.encode(after)}catch(_:Exception){error("Mevcut yazı tipi yeni karakterleri desteklemiyor.")}
                    }
                    val converted=decode(f,encoded)?:error("Yeni yazı güvenli kodlanamadı.")
                    require(converted.text==after) {"Yeni yazı mevcut PDF yazı tipinde gösterilemiyor."}
                    val width=decoded.fold(0f){sum,d->sum+d!!.width}-kern
                    val adjustment=PdfEditRules.adjustment(width,converted.width)
                    newOperand=COSArray().apply{add(COSString(encoded));if(abs(adjustment)>.001f)add(COSFloat(adjustment))}
                    match=i
                }
            }
        }
        require(count==1&&match>0&&newOperand!=null) {
            if(count>1)"Aynı metin birden çok kez var. Benzersiz tam bir metin parçası seçin."
            else "Tek parça halinde eşleşen düzenlenebilir yazı bulunamadı. Taranmış, parçalı veya özel fontlu PDF desteklenmeyebilir."
        }
        tokens[match-1]=newOperand!!
        tokens[match]=Operator.getOperator("TJ")
        val stream=PDStream(doc)
        stream.createOutputStream(COSName.FLATE_DECODE).use{ContentStreamWriter(it).writeTokens(tokens)}
        page.setContents(stream)
    }
    private fun verifyContents(doc:PDDocument) {
        val buffer=ByteArray(8192)
        for(page in doc.pages){
            val b=page.cropBox
            require(b.width>0&&b.height>0){"Geçersiz sayfa boyutu."}
            page.contents?.use{while(it.read(buffer)>=0){}}
        }
    }
    fun run(args:Map<*,*>,preview:Int?=null):String {
        PDFBoxResourceLoader.init(context.applicationContext)
        val operation=args.str("operation")
        require(operation in listOf("sign","edit","protect","unlock","repair")){"Geçersiz işlem."}
        val source=File(args.str("path"));require(source.isFile&&source.length()>0){"PDF dosyası okunamadı."}
        val password=if(operation=="unlock")args.str("password")else ""
        val newPassword=if(operation=="protect")args.str("password")else ""
        if(operation=="protect")PdfEditRules.password(newPassword)
        val stem=args.str("name","Tospik").substringBeforeLast('.').replace(Regex("[^\\p{L}\\p{N}_ -]"),"_").take(60).ifBlank{"Tospik"}
        val suffix=when(operation){"sign"->"imza";"edit"->"duzenle";"protect"->"korumali";"unlock"->"kilit_acildi";else->"onarildi"}
        val output=File(File(context.cacheDir,"exports").apply{mkdirs()},"${stem}_${suffix}_${UUID.randomUUID()}.pdf")
        try {
            PDDocument.load(source,password,memory()).use{doc->
                val count=doc.numberOfPages
                require(count>0){"PDF içinde sayfa bulunamadı."}
                require(doc.signatureDictionaries.isEmpty()){"Dijital imzalı PDF'yi değiştirmek imzayı geçersiz kılabilir."}
                if(operation!="unlock")require(!doc.isEncrypted){"Önce belge sahibi parolasıyla PDF kilidini açın."}
                when(operation){
                    "sign"->if(args.containsKey("canvas"))canvas(doc,args,preview)else signature(doc,args,preview)
                    "edit"->if(args.containsKey("canvas"))canvas(doc,args,preview)else{
                        val index=args.num("page",0);require(index in 0 until count){"Geçersiz sayfa."}
                        val page=doc.getPage(index)
                        if(args.str("mode","add")=="replace")replaceText(doc,page,args)else addText(doc,page,args)
                    }
                    "protect"->{
                        val policy=StandardProtectionPolicy(newPassword,newPassword,AccessPermission())
                        policy.setEncryptionKeyLength(256);policy.setPreferAES(true)
                        doc.protect(policy)
                    }
                    "unlock"->{
                        require(doc.isEncrypted){"PDF parola korumalı değil."}
                        require(doc.currentAccessPermission.isOwnerPermission){"Kilidi kaldırmak için belge sahibi parolası gerekli."}
                        doc.setAllSecurityToBeRemoved(true)
                    }
                    "repair"->verifyContents(doc)
                }
                doc.save(output)
                if(operation=="protect") {
                    var rejected=false
                    try { PDDocument.load(output,"",memory()).use{} }
                    catch(_:InvalidPasswordException){rejected=true}
                    check(rejected){"PDF parola olmadan açılabiliyor; güvenli çıktı oluşturulamadı."}
                }
                PDDocument.load(output,newPassword,memory()).use{verified->
                    check(verified.numberOfPages==count){"Çıktı sayfa sayısı doğrulanamadı."}
                    if(operation=="protect")check(verified.isEncrypted){"Şifreleme doğrulanamadı."}
                    else check(!verified.isEncrypted){"Çıktı şifresiz açılamadı."}
                    if(operation=="repair")verifyContents(verified)
                }
            }
            return output.absolutePath
        }catch(e:Exception){output.delete();throw e}
    }
}
