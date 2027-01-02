import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.text.PDFTextStripper
import com.tom_roush.pdfbox.text.TextPosition
import kotlin.math.abs

/** Extract real positions, font size and basic style. Unsupported rotated
 * text is left to the existing text or appearance conversion modes. */
object PdfLayoutV669 {
    fun ocr(vision:com.google.mlkit.vision.text.Text,width:Int,height:Int):OfficeDocuments.LayoutPage{
        val rows=vision.textBlocks.flatMap{it.lines}.take(1200).mapNotNull{line->
            val b=line.boundingBox?:return@mapNotNull null
            val l=b.left.coerceIn(0,width-1);val t=b.top.coerceIn(0,height-1)
            val r=b.right.coerceIn(l+1,width);val bottom=b.bottom.coerceIn(t+1,height)
            OfficeDocuments.PositionedText(line.text.take(500),l.toDouble(),t.toDouble(),(r-l).toDouble(),(bottom-t).toDouble(),(bottom-t)*.88,"Arial",false,false)
        }
        return OfficeDocuments.LayoutPage(width.toDouble(),height.toDouble(),rows)
    }
    /** Individual PDF glyph bounds for cell assignment, preserving native text. */
    fun gridGlyphs(doc:PDDocument,index:Int,width:Int,height:Int):List<OfficeDocuments.PositionedText>{
        val page=doc.getPage(index);val box=page.cropBox
        if(page.rotation%360!=0||abs(box.lowerLeftX)>.01f||abs(box.lowerLeftY)>.01f)return emptyList()
        val sx=width.toDouble()/box.width;val sy=height.toDouble()/box.height
        val words=mutableListOf<OfficeDocuments.PositionedText>()
        var unsupported=false
        val stripper=object:PDFTextStripper(){
            override fun writeString(text:String,positions:MutableList<TextPosition>){
                for(pos in positions){
                    val value=pos.unicode.orEmpty()
                    if(value.isBlank())continue
                    if(abs(pos.dir)>.01f||words.size>=60000){unsupported=true;continue}
                    val left=pos.xDirAdj*sx;val top=(pos.yDirAdj-pos.heightDir)*sy
                    val w=pos.widthDirAdj*sx;val h=pos.heightDir*sy
                    if(w<=0||h<=0){unsupported=true;continue}
                    val style=PdfFontStyleV698.fromName(pos.font?.name.orEmpty())
                    words.add(OfficeDocuments.PositionedText(value,left,top,w,h,pos.fontSizeInPt*sy,style.family(),style.bold(),style.italic()))
                }
            }
        }.apply{setSortByPosition(true);startPage=index+1;endPage=index+1}
        stripper.getText(doc)
        return if(unsupported)emptyList()else words
    }
    fun gridOcr(vision:com.google.mlkit.vision.text.Text):List<OfficeDocuments.PositionedText>{
        return vision.textBlocks.flatMap{it.lines}.flatMap{it.elements}.mapNotNull{word->
            val b=word.boundingBox?:return@mapNotNull null
            if(b.width()<=0||b.height()<=0)return@mapNotNull null
            OfficeDocuments.PositionedText(word.text,b.left.toDouble(),b.top.toDouble(),b.width().toDouble(),b.height().toDouble(),b.height()*.88,"Arial",false,false)
        }
    }
    /** New form-first candidate, deliberately scoped to PDF tools. Unsupported
     * native images or populated widget appearances retain the old route. */
    fun openFormV697(doc:PDDocument,index:Int,bitmap:android.graphics.Bitmap,pw:Int,ph:Int,words:List<OfficeDocuments.PositionedText>,nativeText:Boolean):TableGridV674.Grid?{
        if(bitmap.width.toLong()*bitmap.height>8_000_000L||words.isEmpty())return null
        if(nativeText&&PdfFormGeometryV697.hasNativeImages(doc.getPage(index)))return null
        val evidence=PdfFormGeometryV697.collect(doc,index,bitmap.width,bitmap.height)
        if(evidence.unsupportedFilledWidget)return null
        OperationProgressV64.check()
        val pixels=IntArray(bitmap.width*bitmap.height);bitmap.getPixels(pixels,0,bitmap.width,0,0,bitmap.width,bitmap.height)
        val form=OpenFormLayoutV697.detectCompactV698(pixels,bitmap.width,bitmap.height,pw.toDouble(),ph.toDouble(),words,evidence.strokes,evidence.controls,nativeText)?:return null
        OperationProgressV64.check()
        android.util.Log.d("OfficeV697","form_labels=${form.labels} controls=${form.controls} rules=${form.rules} vertical=${form.verticalRules} native_rules=${form.nativeRules} rows=${form.grid.rows()} cols=${form.grid.cols()}")
        return form.grid
    }
    /** The compact view is derived from measured rows; the detailed form
     * remains available in the workbook. Closed tables and manual engines
     * never enter this route. */
    fun naturalForm(bitmap:android.graphics.Bitmap,form:TableGridV674.Grid,pw:Int,ph:Int,words:List<OfficeDocuments.PositionedText>):TableGridV674.Grid?{
        OperationProgressV64.check()
        if(bitmap.width.toLong()*bitmap.height>8_000_000L)return null
        val pixels=IntArray(bitmap.width*bitmap.height);bitmap.getPixels(pixels,0,bitmap.width,0,0,bitmap.width,bitmap.height)
        val detail=FormGridV679.compact(TableGridV674.detectForm684(pixels,bitmap.width,bitmap.height,pw.toDouble(),ph.toDouble(),words,true,true))?:return null
        val rows=DocumentEngineV685.compact(detail,bitmap.width,bitmap.height,pw.toDouble(),ph.toDouble(),words)?:return null
        OperationProgressV64.check()
        val natural=OpenFormLayoutV697.naturalSheet(form,rows,words)
        return OpenFormLayoutV697.mergedRowsV7196(natural,words)?:natural
    }
    fun grid(bitmap:android.graphics.Bitmap,pageWidth:Int,pageHeight:Int,words:List<OfficeDocuments.PositionedText>,context:android.content.Context?=null,engine:String="auto"):TableGridV674.Grid?{
        if(words.isEmpty())return null
        val pixels=IntArray(bitmap.width*bitmap.height)
        bitmap.getPixels(pixels,0,bitmap.width,0,0,bitmap.width,bitmap.height)
        val pw=pageWidth.toDouble();val ph=pageHeight.toDouble()
        val exact=TableGridV674.detect(pixels,bitmap.width,bitmap.height,pw,ph,words)
        if(exact!=null&&DocumentEngineV685.preserves(exact,words)&&(engine!="auto"||EngineManagerV688.acceptClosed(exact,words)))return exact // closed ruled tables retain their geometry
        if(engine=="auto"&&DocumentLayoutV689.classify(pixels,bitmap.width,bitmap.height,words,exact)==DocumentLayoutV689.Kind.PHOTO_LAYOUT){
            val compact=DocumentLayoutV689.photoTextGrid(bitmap.width,bitmap.height,pw,ph,words)
            if(compact!=null&&DocumentEngineV685.preserves(compact,words))return compact
        }
        fun old()=FormGridV679.compact(TableGridV674.detectForm677(pixels,bitmap.width,bitmap.height,pw,ph,words))
            ?:FormGridV679.compact(TableGridV674.detectForm678(pixels,bitmap.width,bitmap.height,pw,ph,words))
        fun learned()=context?.let{TableModelV681.grid(it,bitmap,pixels,pw,ph,words)}
        fun detailed()=FormGridV679.compact(TableGridV674.detectForm684(pixels,bitmap.width,bitmap.height,pw,ph,words,true,true))
            ?:FormGridV679.compact(TableGridV674.detectForm683(pixels,bitmap.width,bitmap.height,pw,ph,words,true))?:old()
        fun compact(base:TableGridV674.Grid?)=DocumentEngineV685.compact(base,bitmap.width,bitmap.height,pw,ph,words)
        return when(engine){
            "learned"->learned()?.takeIf{DocumentEngineV685.preserves(it,words)}?:detailed()?.let{DocumentEngineV685.choose(it,compact(it),words)}?:compact(null)
            "ppt","word"->learned()?.takeIf{DocumentEngineV685.preserves(it,words)}
            "classic"->old()?.takeIf{DocumentEngineV685.preserves(it,words)}
            else->{
                val detail=detailed()
                val base=old()
                val page=TospikDocumentV688.page("table",bitmap.width.toDouble(),bitmap.height.toDouble(),words,TospikDocumentV688.Source.LAYOUT_INPUT,"layout-input")
                // Prefer a compact grid with measured lines rather than a borderless candidate.
                // Origin is geometry only here; the OCR/native route retains its original words.
                val choice=EngineManagerV688.choose(page,exact,base,detail,compact(detail),compact(null))
                choice.grid?.takeIf{DocumentEngineV685.preserves(it,words)}?.let{chosen->
                    if(choice.kind==EngineManagerV688.Kind.OPEN_FORM){
                        TableGridV674.preserveCheckboxesV695(chosen,pixels,bitmap.width,bitmap.height)
                        TableGridV674.refinePaleControlsV696(chosen,pixels,bitmap.width,bitmap.height,words).takeIf{DocumentEngineV685.preserves(it,words)}?:chosen
                    }else chosen
                }
            }
        }
    }
    fun page(doc:PDDocument,index:Int,preserveFamilyV688:Boolean=false):OfficeDocuments.LayoutPage{
        val p=doc.getPage(index);val b=p.cropBox
        val rows=mutableListOf<OfficeDocuments.PositionedText>()
        val rotated=p.rotation%360!=0||abs(b.lowerLeftX)>.01f||abs(b.lowerLeftY)>.01f
        if(!rotated){
            val stripper=object:PDFTextStripper(){
                override fun writeString(text:String,positions:MutableList<TextPosition>){
                    if(text.isBlank()||positions.isEmpty()||text.length>500||rows.size>=1200||positions.any{abs(it.dir)>.01f})return
                    val left=positions.minOf{it.xDirAdj}.coerceIn(0f,b.width)
                    val right=positions.maxOf{it.xDirAdj+it.widthDirAdj}.coerceIn(left,b.width)
                    val top=positions.minOf{it.yDirAdj-it.heightDir}.coerceIn(0f,b.height)
                    val bottom=positions.maxOf{it.yDirAdj+it.heightDir*.25f}.coerceIn(top,b.height)
                    if(right-left<=.1f||bottom-top<=.1f)return
                    val first=positions.first();val name=first.font?.name.orEmpty().substringAfter('+')
                    val lower=name.lowercase(java.util.Locale.ROOT)
                    val family=when{
                        lower.contains("times")||lower.contains("serif")&&!lower.contains("sans")->"Times New Roman"
                        lower.contains("courier")||lower.contains("mono")->"Courier New"
                        else->"Arial"
                    }
                    val fontSize=first.fontSizeInPt.toDouble().coerceIn(2.0,144.0)
                    val originalFamily=if(preserveFamilyV688&&name.isNotBlank())name.substringBefore('-').take(100)else family
                    rows.add(OfficeDocuments.PositionedText(text,left.toDouble(),top.toDouble(),(right-left).toDouble(),(bottom-top).toDouble(),fontSize,originalFamily,
                        listOf("bold","heavy","black","demi").any{lower.contains(it)},lower.contains("italic")||lower.contains("oblique")))
                }
            }.apply{setSortByPosition(true);startPage=index+1;endPage=index+1}
            stripper.getText(doc)
        }
        return OfficeDocuments.LayoutPage(b.width.toDouble(),b.height.toDouble(),rows)
    }
}
