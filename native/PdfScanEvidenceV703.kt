import com.tom_roush.pdfbox.contentstream.operator.Operator
import com.tom_roush.pdfbox.cos.COSDictionary
import com.tom_roush.pdfbox.cos.COSName
import com.tom_roush.pdfbox.cos.COSNumber
import com.tom_roush.pdfbox.cos.COSStream
import com.tom_roush.pdfbox.pdfparser.PDFStreamParser
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.PDResources
import com.tom_roush.pdfbox.pdmodel.graphics.form.PDFormXObject
import com.tom_roush.pdfbox.pdmodel.graphics.image.PDImageXObject
import java.io.ByteArrayOutputStream
import java.util.ArrayDeque
import java.util.Collections
import java.util.IdentityHashMap

/** Evidence for direct, nearly full-page image scans, not generic graphics.
 * Unknown paint operators, clipping, resource graphs and shared mixed uses
 * conservatively fall back to the existing V702 image policy. */
object PdfScanEvidenceV703 {
    private fun key(s:String)=COSName.getPDFName(s)
    private fun safeGraphicsState(resources:PDResources,name:COSName):Boolean {
        val states=resources.cosObject.getDictionaryObject(key("ExtGState")) as? COSDictionary?:return false
        val state=states.getDictionaryObject(name) as? COSDictionary?:return false
        val allowed=setOf("Type","BM","ca","CA").map{key(it)}.toSet()
        if(state.keySet().any{it !in allowed})return false
        if(state.getDictionaryObject(key("Type"))?.let{it!=key("ExtGState")}==true)return false
        if(state.getDictionaryObject(key("BM"))?.let{it!=key("Normal")}==true)return false
        for(k in listOf("ca","CA")){
            val value=state.getDictionaryObject(key(k))?:continue
            if((value as? COSNumber)?.doubleValue()!=1.0)return false
        }
        return true
    }
    private fun directScan(page:PDPage):COSStream? {
        val r=page.resources?:return null
        if(page.annotations.isNotEmpty())return null
        val names=r.xObjectNames.toList()
        if(names.size!=1)return null
        val image=r.getXObject(names[0]) as? PDImageXObject?:return null
        val box=page.cropBox
        if(box.width<=0f||box.height<=0f)return null
        val bytes=ByteArrayOutputStream()
        page.contents?.use{input->val buf=ByteArray(4096);while(true){OperationProgressV64.check();val n=input.read(buf);if(n<0)break;if(bytes.size()+n>65536)return null;bytes.write(buf,0,n)}}
        val parser=PDFStreamParser(bytes.toByteArray());parser.parse()
        val tokens=parser.tokens
        if(tokens.size>512)return null
        var m=ScanCompressionV703.identity();val stack=ArrayDeque<DoubleArray>();val args=mutableListOf<Any>()
        var draws=0;var path=false;var clip=false
        fun numbers(n:Int):DoubleArray? {
            if(args.size!=n)return null
            return DoubleArray(n){i->(args[i] as? COSNumber)?.doubleValue()?:Double.NaN}.takeIf{a->a.all{it.isFinite()}}
        }
        fun covers(matrix:DoubleArray,fraction:Double)=ScanCompressionV703.covers(matrix,box.lowerLeftX.toDouble(),box.lowerLeftY.toDouble(),box.width.toDouble(),box.height.toDouble(),fraction)
        for(t in tokens){
            val op=t as? Operator
            if(op==null){args.add(t);if(args.size>6)return null;continue}
            // Permit only a simple full-page rectangular clip and normal opaque state.
            if(path&&op.name !in listOf("W","W*","n"))return null
            when(op.name){
                "q"->{if(args.isNotEmpty()||stack.size>=16)return null;stack.push(m.copyOf())}
                "Q"->{if(args.isNotEmpty()||stack.isEmpty())return null;m=stack.pop()}
                "cm"->{val n=numbers(6)?:return null;m=ScanCompressionV703.multiply(m,n)}
                "re"->{val n=numbers(4)?:return null;if(path||draws!=0||!covers(ScanCompressionV703.multiply(m,doubleArrayOf(n[2],0.0,0.0,n[3],n[0],n[1])),.999))return null;path=true;clip=false}
                "W","W*"->{if(args.isNotEmpty()||!path||clip)return null;clip=true}
                "n"->{if(args.isNotEmpty()||!path)return null;path=false;clip=false}
                "gs"->{val name=args.singleOrNull() as? COSName?:return null;if(!safeGraphicsState(r,name))return null}
                "Do"->{if(args.singleOrNull()!=names[0]||draws!=0||!covers(m,.85))return null;draws++}
                else->return null
            }
            args.clear()
        }
        return image.cosObject.takeIf{draws==1&&args.isEmpty()&&stack.isEmpty()&&!path&&!clip}
    }
    /** An image is eligible only when all its uses seen in the page/form
     * resource graph agree. Ambiguous/malformed graphs disable scan routing. */
    fun collect(doc:PDDocument):Set<COSStream> {
        val eligible=Collections.newSetFromMap(IdentityHashMap<COSStream,Boolean>())
        val rejected=Collections.newSetFromMap(IdentityHashMap<COSStream,Boolean>())
        val formQueue=ArrayDeque<PDResources>()
        val seen=Collections.newSetFromMap(IdentityHashMap<COSDictionary,Boolean>())
        try {
            for(page in doc.pages){
                OperationProgressV64.check()
                val r=page.resources?:continue
                val scan=directScan(page)
                for(n in r.xObjectNames){when(val x=r.getXObject(n)){
                    is PDImageXObject->if(x.cosObject===scan)eligible.add(x.cosObject)else rejected.add(x.cosObject)
                    is PDFormXObject->x.resources?.let{formQueue.add(it)}
                }}
                if(eligible.size+rejected.size>20000)return emptySet()
            }
            while(formQueue.isNotEmpty()){
                OperationProgressV64.check()
                val r=formQueue.removeFirst();if(!seen.add(r.cosObject))continue
                if(seen.size>5000)return emptySet()
                for(n in r.xObjectNames){when(val x=r.getXObject(n)){
                    is PDImageXObject->rejected.add(x.cosObject)
                    is PDFormXObject->x.resources?.let{formQueue.add(it)}
                }}
            }
        }catch(e:java.util.concurrent.CancellationException){throw e}catch(_:Exception){return emptySet()}
        eligible.removeAll(rejected);return eligible
    }
}
