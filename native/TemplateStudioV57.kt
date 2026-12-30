import android.content.Context
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.common.PDRectangle
import com.tom_roush.pdfbox.pdmodel.font.PDType0Font
import java.io.File
import java.util.UUID

/** Converts the preview's bounded normalized vector instructions into a real PDF. */
class TemplateStudioV57(private val context:Context){
    private fun drawParagraphV673(cs:PDPageContentStream,face:PDType0Font,command:Map<*,*>,text:String,w:Float,h:Float,x:Float,y:Float){
        val width=minOf((command["wrapWidth"] as Number).toFloat().coerceIn(.12f,.95f)*w,w-x)
        val height=minOf((command["boxHeight"] as? Number)?.toFloat()?.coerceIn(.045f,.75f)?.times(h)?:h*.18f,y)
        require(width>0&&height>0)
        var size=((command["size"] as Number).toFloat()*w).coerceIn(1f,144f)
        fun measure(value:String)=face.getStringWidth(value)/1000f*size
        fun wrap():List<String>{
            val out=mutableListOf<String>()
            for(paragraph in text.lines()){
                if(paragraph.isEmpty()){out.add("");continue}
                var rest=paragraph
                while(rest.isNotEmpty()){
                    if(measure(rest)<=width){out.add(rest);break}
                    var end=0;var space=-1
                    while(end<rest.length){
                        val next=end+Character.charCount(rest.codePointAt(end))
                        if(end>0&&measure(rest.substring(0,next))>width)break
                        if(rest[end].isWhitespace())space=end
                        end=next
                    }
                    val split=if(space>0)space else end.coerceAtLeast(1)
                    out.add(rest.substring(0,split).trimEnd());rest=rest.substring(split).trimStart()
                }
            }
            return out
        }
        val minimum=minOf(size,w*.007f).coerceAtLeast(1f);var lines=wrap()
        while(lines.size*size*1.15f>height&&size>minimum){size=maxOf(minimum,size*.94f);lines=wrap()}
        require(lines.size*size*1.15f<=height){"Paragraph does not fit; enlarge the text box."}
        for((i,line) in lines.withIndex()){
            val baseline=y-size-i*size*1.15f
            val left=when(command["align"]){"center"->x+(width-measure(line))/2;"right"->x+width-measure(line);else->x}
            cs.beginText();cs.setFont(face,size)
            if(command["align"]=="justify"&&i<lines.lastIndex&&line.contains(" ")){
                val words=line.split(Regex("\\s+"));val gap=(width-words.sumOf{measure(it).toDouble()}.toFloat())/(words.size-1)
                var xx=x
                for(word in words){cs.setTextMatrix(com.tom_roush.pdfbox.util.Matrix.getTranslateInstance(xx,baseline));cs.showText(word);xx+=measure(word)+gap}
            }else{cs.newLineAtOffset(left,baseline);cs.showText(line)}
            cs.endText()
            val end=left+measure(line)
            if(command["underline"]==true){cs.moveTo(left,baseline-size*.12f);cs.lineTo(end,baseline-size*.12f);cs.stroke()}
            if(command["strike"]==true){cs.moveTo(left,baseline+size*.30f);cs.lineTo(end,baseline+size*.30f);cs.stroke()}
        }
    }
    fun create(args:Map<*,*>):String{
        val commands=(args["commands"] as? List<*>)?.map{it as? Map<*,*> ?: error("Invalid command")}?:error("Missing template")
        require(commands.size<=1500)
        val count=(args["count"] as? Number)?.toInt()?:1
        require(count in 1..50)
        val paper=args["paper"] as? String?:"A4"
        val landscape=args["landscape"]==true
        val dims=if(paper=="Legal") {if(landscape)floatArrayOf(1008f,612f)else floatArrayOf(612f,1008f)} else TextDocumentV45.pageSize(paper,landscape)
        val w=dims[0];val h=dims[1]
        val target=File(File(context.cacheDir,"exports").apply{mkdirs()},"template_"+UUID.randomUUID()+".pdf")
        PDFBoxResourceLoader.init(context.applicationContext)
        try{
            PDDocument().use{doc->
                val fonts=mutableMapOf<String,PDType0Font>()
                val families=setOf("BarlowCondensed","BodoniModa","Carlito","CormorantGaramond","DMSans","Fraunces","IBMPlexSans","Inter","Jost","LiberationSerif","Lora","Merriweather","Montserrat","Nunito","OpenSans","PlayfairDisplay","Poppins","Raleway","Roboto","WorkSans")
                fun face(command:Map<*,*>):PDType0Font {
                    val family=(command["font"] as? String)?.takeIf{it in families}?:"Roboto"
                    val style=when {
                        command["bold"]==true&&command["italic"]==true -> "BoldItalic"
                        command["bold"]==true -> "Bold"
                        command["italic"]==true -> "Italic"
                        else -> "Regular"
                    }
                    return fonts.getOrPut("$family/$style"){context.assets.open("flutter_assets/assets/fonts_v669/$family/$style.ttf").use{PDType0Font.load(doc,it,false)}}
                }
                fun color(value:Any?):Int=(value as? Number)?.toInt()?.and(0xffffff)?:0xffffff
                fun rgb(c:Int)=floatArrayOf(((c shr 16)and 255)/255f,((c shr 8)and 255)/255f,(c and 255)/255f)
                repeat(count){
                    val p=PDPage(PDRectangle(w,h));doc.addPage(p)
                    PDPageContentStream(doc,p).use{cs->
                        val bg=rgb(color(args["background"]));cs.setNonStrokingColor(bg[0],bg[1],bg[2]);cs.addRect(0f,0f,w,h);cs.fill()
                        cs.setLineWidth((w*.0012f).coerceAtLeast(.4f))
                        for(command in commands){
                            fun n(k:String):Float{val v=(command[k] as? Number)?.toFloat()?:error("Missing coordinate");require(v.isFinite()&&v in 0f..1f);return v}
                            val x=n("x")*w;val y=h-n("y")*h
                            val c=rgb(color(command["color"]));cs.setStrokingColor(c[0],c[1],c[2]);cs.setNonStrokingColor(c[0],c[1],c[2])
                            when(command["type"]){
                                "line"->{cs.moveTo(x,y);cs.lineTo(n("x2")*w,h-n("y2")*h);cs.stroke()}
                                "rect"->{val rw=n("w")*w;val rh=n("h")*h;cs.addRect(x,y-rh,rw,rh);if(command["fill"]==true)cs.fill()else cs.stroke()}
                                "text"->{val text=(command["text"] as? String ?: "");val face=face(command)
                                    require(text.length<=(if(command["wrapWidth"]!=null)1000 else 150))
                                    val angle=(command["rotation"] as? Number)?.toDouble() ?: 0.0
                                    require(angle.isFinite()&&angle in -180.0..180.0)
                                    cs.saveGraphicsState()
                                    try{
                                    if(angle!=0.0){
                                        cs.transform(com.tom_roush.pdfbox.util.Matrix.getTranslateInstance(x,y))
                                        cs.transform(com.tom_roush.pdfbox.util.Matrix.getRotateInstance(-Math.toRadians(angle),0f,0f))
                                        cs.transform(com.tom_roush.pdfbox.util.Matrix.getTranslateInstance(-x,-y))
                                    }
                                    if(command["wrapWidth"]!=null){drawParagraphV673(cs,face,command,text,w,h,x,y);continue}
                                    require(!text.contains('\n'))
                                    val fs=(n("size")*w).coerceIn(1f,144f)
                                    val width=face.getStringWidth(text)/1000f*fs
                                    val available=(w-x-w*.013f).coerceAtLeast(1f)
                                    val fitted=if(width>available)fs*available/width else fs
                                    cs.beginText();cs.setFont(face,fitted);cs.newLineAtOffset(x,y);cs.showText(text);cs.endText()
                                    if(command["underline"]==true||command["strike"]==true){
                                        val right=x+face.getStringWidth(text)/1000f*fitted
                                        cs.setLineWidth((fitted*.055f).coerceAtLeast(.3f))
                                        if(command["underline"]==true){val line=y-fitted*.12f;cs.moveTo(x,line);cs.lineTo(right,line);cs.stroke()}
                                        if(command["strike"]==true){val line=y+fitted*.30f;cs.moveTo(x,line);cs.lineTo(right,line);cs.stroke()}
                                        cs.setLineWidth((w*.0012f).coerceAtLeast(.4f))
                                    }}finally{cs.restoreGraphicsState()}}
                                else->error("Unsupported drawing command")
                            }
                        }
                    }
                    OperationProgressV64.units(it+1,count)
                }
                doc.save(target)
            }
            PDDocument.load(target).use{check(it.numberOfPages==count)}
            return target.absolutePath
        }catch(e:Exception){target.delete();throw e}
    }
}
