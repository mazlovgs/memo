import com.tom_roush.pdfbox.contentstream.operator.Operator
import com.tom_roush.pdfbox.cos.COSNumber
import com.tom_roush.pdfbox.pdfparser.PDFStreamParser
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.graphics.image.PDImageXObject
import com.tom_roush.pdfbox.pdmodel.interactive.form.PDCheckBox
import com.tom_roush.pdfbox.pdmodel.interactive.form.PDTextField
import java.io.ByteArrayOutputStream
import java.util.ArrayDeque
import kotlin.math.*

/** Bounded native PDF evidence. Only straight painted paths are proposed;
 * clipping, curves and nested XObjects fall back to rendered-page evidence.
 * Nothing is read from or written to a network service. */
object PdfFormGeometryV697 {
    data class Evidence(val strokes:List<IntArray>,val controls:List<IntArray>,val unsupportedFilledWidget:Boolean)
    private data class State(val m:DoubleArray,val clipped:Boolean=false)
    private fun identity()=doubleArrayOf(1.0,0.0,0.0,1.0,0.0,0.0)
    private fun point(m:DoubleArray,x:Double,y:Double)=doubleArrayOf(m[0]*x+m[2]*y+m[4],m[1]*x+m[3]*y+m[5])
    private fun multiply(a:DoubleArray,b:DoubleArray)=doubleArrayOf(a[0]*b[0]+a[2]*b[1],a[1]*b[0]+a[3]*b[1],a[0]*b[2]+a[2]*b[3],a[1]*b[2]+a[3]*b[3],a[0]*b[4]+a[2]*b[5]+a[4],a[1]*b[4]+a[3]*b[5]+a[5])
    fun hasNativeImages(page:PDPage):Boolean=try{val r=page.resources;r!=null&&r.xObjectNames.any{r.getXObject(it) is PDImageXObject}}catch(_:Exception){true}
    private fun strokes(page:PDPage,width:Int,height:Int):List<IntArray>{
        val crop=page.cropBox
        if(page.rotation%360!=0||crop.width<=0f||crop.height<=0f)return emptyList()
        val bytes=ByteArrayOutputStream()
        page.contents?.use{input->val buf=ByteArray(8192);while(true){val n=input.read(buf);if(n<0)break;if(bytes.size()+n>4*1024*1024)return emptyList();bytes.write(buf,0,n)}}
        val parser=PDFStreamParser(bytes.toByteArray());parser.parse();val tokens=parser.tokens
        if(tokens.size>250000)return emptyList()
        val sx=width.toDouble()/crop.width;val sy=height.toDouble()/crop.height
        var state=State(identity());val stack=ArrayDeque<State>();val path=mutableListOf<DoubleArray>();val result=mutableListOf<IntArray>()
        var start:DoubleArray?=null;var last:DoubleArray?=null;var invalid=false;var pendingClip=false
        fun move(x:Double,y:Double){val p=point(state.m,x,y);start=p;last=p}
        fun line(p:DoubleArray){val a=last;if(a!=null)path.add(doubleArrayOf(a[0],a[1],p[0],p[1]));last=p;if(path.size>6000)invalid=true}
        fun close(){start?.let{line(it)}}
        fun flush(paint:Boolean){
            if(paint&&!invalid&&!state.clipped&&!pendingClip){for(q in path){
                val ax=(q[0]-crop.lowerLeftX)*sx;val ay=(crop.upperRightY-q[1])*sy
                val bx=(q[2]-crop.lowerLeftX)*sx;val by=(crop.upperRightY-q[3])*sy
                if(!listOf(ax,ay,bx,by).all{it.isFinite()})continue
                if(min(ax,bx)<-1||max(ax,bx)>width+1||min(ay,by)<-1||max(ay,by)>height+1)continue
                if(abs(ay-by)<=1.5&&abs(ax-bx)>=width*.035){val y=((ay+by)/2).roundToInt().coerceIn(0,height-1);result.add(intArrayOf(min(ax,bx).roundToInt().coerceIn(0,width),y,max(ax,bx).roundToInt().coerceIn(0,width),y))}
                else if(abs(ax-bx)<=1.5&&abs(ay-by)>=height*.035){val x=((ax+bx)/2).roundToInt().coerceIn(0,width-1);result.add(intArrayOf(x,min(ay,by).roundToInt().coerceIn(0,height),x,max(ay,by).roundToInt().coerceIn(0,height)))}
                if(result.size>240)break
            }}
            if(pendingClip)state=state.copy(clipped=true)
            path.clear();start=null;last=null;invalid=false;pendingClip=false
        }
        fun args(i:Int,n:Int):DoubleArray?{if(i<n)return null;val a=DoubleArray(n);for(j in 0 until n){a[j]=(tokens[i-n+j] as? COSNumber)?.doubleValue()?:return null;if(!a[j].isFinite())return null};return a}
        for(i in tokens.indices){when((tokens[i] as? Operator)?.name){
            "q"->{if(stack.size>=64)return emptyList();stack.push(state)}
            "Q"->{if(stack.isEmpty())return emptyList();state=stack.pop()}
            "cm"->args(i,6)?.let{state=state.copy(m=multiply(state.m,it))}?:run{invalid=true}
            "m"->args(i,2)?.let{move(it[0],it[1])}?:run{invalid=true}
            "l"->args(i,2)?.let{line(point(state.m,it[0],it[1]))}?:run{invalid=true}
            "re"->args(i,4)?.let{a->move(a[0],a[1]);line(point(state.m,a[0]+a[2],a[1]));line(point(state.m,a[0]+a[2],a[1]+a[3]));line(point(state.m,a[0],a[1]+a[3]));close()}?:run{invalid=true}
            "h"->close()
            "c","v","y"->invalid=true
            "W","W*"->pendingClip=true
            "s","b","b*"->{close();flush(true)}
            "S","B","B*"->flush(true)
            "f","F","f*","n"->flush(false)
        };if(result.size>240)return emptyList()}
        return result
    }
    fun collect(doc:PDDocument,index:Int,w:Int,h:Int):Evidence {
        val page=doc.getPage(index);val controls=mutableListOf<IntArray>();var filled=false
        try{
            val fields=doc.documentCatalog.acroForm?.fieldTree
            if(fields!=null){val annotations=page.annotations.map{it.cosObject}.toSet();val crop=page.cropBox
                for(field in fields){for(widget in field.widgets){
                    if(widget.page?.cosObject!=page.cosObject&&widget.cosObject !in annotations)continue
                    val rect=widget.rectangle?:continue
                    val empty=when(field){is PDCheckBox->field.valueAsString=="Off"||field.valueAsString.isBlank();is PDTextField->field.valueAsString.isBlank();else->false}
                    if(!empty){filled=true;continue}
                    val box=PdfDisplayGeometry.normalizedWidgetV683(crop.lowerLeftX,crop.lowerLeftY,crop.width,crop.height,page.rotation,rect.lowerLeftX,rect.lowerLeftY,rect.upperRightX,rect.upperRightY)?:continue
                    val l=floor(box[0]*w).toInt().coerceIn(0,w);val t=floor(box[1]*h).toInt().coerceIn(0,h);val r=ceil((box[0]+box[2])*w).toInt().coerceIn(0,w);val b=ceil((box[1]+box[3])*h).toInt().coerceIn(0,h)
                    if(r-l>=4&&b-t>=4&&r-l<=w*.65&&b-t<=h*.12&&controls.size<80)controls.add(intArrayOf(l,t,r,b))
                }}
            }
        }catch(_:Exception){filled=true}
        val lines=try{strokes(page,w,h)}catch(_:Exception){emptyList()}
        return Evidence(lines,controls,filled)
    }
}
