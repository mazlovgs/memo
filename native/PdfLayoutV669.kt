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
    fun page(doc:PDDocument,index:Int):OfficeDocuments.LayoutPage{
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
                    rows.add(OfficeDocuments.PositionedText(text,left.toDouble(),top.toDouble(),(right-left).toDouble(),(bottom-top).toDouble(),fontSize,family,
                        listOf("bold","heavy","black","demi").any{lower.contains(it)},lower.contains("italic")||lower.contains("oblique")))
                }
            }.apply{setSortByPosition(true);startPage=index+1;endPage=index+1}
            stripper.getText(doc)
        }
        return OfficeDocuments.LayoutPage(b.width.toDouble(),b.height.toDouble(),rows)
    }
}
