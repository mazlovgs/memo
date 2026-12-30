import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.Build
import android.os.Environment
import java.io.ByteArrayOutputStream
import java.io.File
import kotlin.math.max
import kotlin.math.roundToInt

/** Read-only discovery of public shared storage after explicit Android grant. */
class DeviceFilesV55(private val context: Context) {
    companion object {
        fun granted(): Boolean = Build.VERSION.SDK_INT >= 30 && Environment.isExternalStorageManager()
    }
    private val extensions = setOf("pdf","jpg","jpeg","png","webp","bmp","heic","heif","doc","docx","xls","xlsx","ppt","pptx","txt","rtf","csv","odt","ods","odp")
    fun list(): List<Map<String,Any>> {
        if (!granted()) return DeviceFilesV54(context).list()
        val rows=mutableListOf<Map<String,Any>>()
        val roots=linkedSetOf<File>()
        roots.add(Environment.getExternalStorageDirectory())
        context.getExternalFilesDirs(null).filterNotNull().forEach { dir ->
            // Android/data/<package>/files -> shared volume root (including SD).
            dir.parentFile?.parentFile?.parentFile?.parentFile?.let { roots.add(it) }
        }
        val visited=hashSetOf<String>()
        val queue=java.util.ArrayDeque<Pair<File,Int>>()
        val preferred=listOf("Download","Documents","DCIM","Pictures","WhatsApp","Android/media")
        val bases=roots.mapNotNull { try { it.canonicalFile } catch (_:Exception){null} }
        for(root in bases) for(name in preferred) queue.add(File(root,name) to 0)
        for(root in bases) queue.add(root to 0)
        var examined=0
        while(queue.isNotEmpty() && examined<30000 && rows.size<8000) {
            val (dir,depth)=queue.removeFirst()
            if(depth>14)continue
            val canonical=try{dir.canonicalFile}catch(_:Exception){continue}
            val base=bases.firstOrNull{canonical.path==it.path || canonical.path.startsWith(it.path+File.separator)}?:continue
            val relative=canonical.path.removePrefix(base.path).trimStart('/')
            if(relative.split('/').any{it.startsWith(".")} || relative=="Android/data" || relative.startsWith("Android/data/") || relative=="Android/obb" || relative.startsWith("Android/obb/"))continue
            if(!visited.add(canonical.path))continue
            val children=try{canonical.listFiles()}catch(_:Exception){null}?:continue
            for(file in children){
                if(examined++>=30000 || rows.size>=8000)break
                if(file.name.startsWith("."))continue
                if(file.isDirectory){queue.add(file to depth+1);continue}
                if(file.extension.lowercase() !in extensions || !file.isFile || !file.canRead())continue
                val safe=try{file.canonicalFile}catch(_:Exception){continue}
                if(safe.parentFile!=canonical)continue
                rows.add(mapOf("uri" to Uri.fromFile(safe).toString(),"name" to safe.name,"size" to safe.length(),"modified" to safe.lastModified(),"source" to "device"))
            }
        }
        // Keep explicitly connected cloud/document trees available; local MediaStore
        // duplicates are intentionally excluded while full access is enabled.
        rows.addAll(DeviceFilesV54(context).list(includeMedia=false))
        return rows.distinctBy{it["uri"]}.sortedByDescending{it["modified"] as Long}.take(2000)
    }

    /** Fast indexed metadata for the first paint. No per-document decode or open. */
    fun recent():List<Map<String,Any>> {
        if(!granted())return emptyList()
        val rows=mutableListOf<Map<String,Any>>()
        val root=try{Environment.getExternalStorageDirectory().canonicalFile}catch(_:Exception){return emptyList()}
        val queue=java.util.ArrayDeque<Pair<File,Int>>()
        for(name in listOf("Download","Documents"))queue.add(File(root,name) to 0)
        var inspected=0
        val visited=hashSetOf<String>()
        while(queue.isNotEmpty()&&inspected<1500&&rows.size<180){
            val (dir,depth)=queue.removeFirst()
            val safe=try{dir.canonicalFile}catch(_:Exception){continue}
            if(!safe.path.startsWith(root.path+File.separator)||safe.path!=dir.absolutePath||!visited.add(safe.path))continue
            val children=try{safe.listFiles()}catch(_:Exception){null}?:continue
            for(file in children){
                if(inspected++>=1500||rows.size>=180)break
                if(file.name.startsWith("."))continue
                if(file.isDirectory){if(depth<2)queue.add(file to depth+1);continue}
                if(file.extension.lowercase() !in extensions||!file.isFile||!file.canRead())continue
                val canonical=try{file.canonicalFile}catch(_:Exception){continue}
                if(canonical.parentFile!=safe)continue
                rows.add(mapOf("uri" to Uri.fromFile(canonical).toString(),"name" to canonical.name,"size" to canonical.length(),"modified" to canonical.lastModified(),"source" to "device"))
            }
        }
        // Return this fast first paint immediately; full discovery runs separately.
        if(rows.isNotEmpty())return rows.sortedByDescending{it["modified"] as Long}
        val resolver=context.contentResolver
        try {
            for(volume in android.provider.MediaStore.getExternalVolumeNames(context)){
                val base=android.provider.MediaStore.Files.getContentUri(volume)
                resolver.query(base,arrayOf("_data","_display_name","_size","date_modified"),null,null,"date_modified DESC")?.use { cursor ->
                    var checked=0
                    while(cursor.moveToNext()&&checked++<1800&&rows.size<180){
                        val raw=cursor.getString(0)?:continue
                        val file=File(raw)
                        if(file.extension.lowercase() !in extensions)continue
                        if(raw.split('/').any{it.startsWith(".")}||raw.contains("/Android/data/")||raw.contains("/Android/obb/"))continue
                        val safe=try{file.canonicalFile}catch(_:Exception){continue}
                        if(safe.path.split('/').any{it.startsWith(".")}||safe.path.contains("/Android/data/")||safe.path.contains("/Android/obb/"))continue
                        if(!safe.isFile||!safe.canRead())continue
                        rows.add(mapOf("uri" to Uri.fromFile(safe).toString(),"name" to safe.name,"size" to safe.length(),"modified" to safe.lastModified(),"source" to "device"))
                    }
                }
            }
        }catch(_:Exception){}
        return rows.distinctBy{it["uri"]}.sortedByDescending{it["modified"] as Long}
    }
    private val cache get()=context.getSharedPreferences("device_metadata_v56",Context.MODE_PRIVATE)
    fun cached():List<Map<String,Any>> {
        if(!granted()){cache.edit().clear().apply();return emptyList()}
        return try{
            val json=org.json.JSONArray(cache.getString("rows","[]"))
            (0 until json.length()).mapNotNull{ i ->
                val o=json.getJSONObject(i)
                val raw=o.getString("uri")
                if(!raw.startsWith("file:"))null else
                  mapOf("uri" to raw,"name" to o.getString("name"),"size" to o.getLong("size"),"modified" to o.getLong("modified"),"source" to "device")
            }
        }catch(_:Exception){emptyList()}
    }
    fun saveCache(rows:List<Map<String,Any>>){
        if(!granted())return
        val array=org.json.JSONArray()
        rows.filter{(it["uri"] as? String)?.startsWith("file:")==true}.take(400).forEach{array.put(org.json.JSONObject(it))}
        cache.edit().putString("rows",array.toString()).apply()
    }

    /** Bounded preview only; never imports or modifies the user's document. */
    fun thumbnail(raw:String,name:String):ByteArray? {
        val uri=Uri.parse(raw)
        val ext=name.substringAfterLast('.', "").lowercase()
        if(uri.scheme=="file" && !granted())return null
        if(ext !in setOf("pdf","jpg","jpeg","png","webp","bmp","heic","heif"))return null
        val resolver=context.contentResolver
        val bitmap=if(ext=="pdf") {
            val fd=resolver.openFileDescriptor(uri,"r")?:return null
            val renderer=try{PdfRenderer(fd)}catch(e:Exception){fd.close();return null}
            renderer.use { r ->
                if(r.pageCount==0)return null
                r.openPage(0).use { page ->
                    val scale=320.0/max(page.width,page.height)
                    Bitmap.createBitmap((page.width*scale).roundToInt().coerceAtLeast(1),(page.height*scale).roundToInt().coerceAtLeast(1),Bitmap.Config.ARGB_8888).also {
                        it.eraseColor(Color.WHITE)
                        page.render(it,null,null,PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                    }
                }
            }
        } else {
            val bounds=BitmapFactory.Options().apply{inJustDecodeBounds=true}
            resolver.openInputStream(uri)?.use{BitmapFactory.decodeStream(it,null,bounds)}?:Unit
            if(bounds.outWidth<=0||bounds.outHeight<=0)return null
            var sample=1
            while(max(bounds.outWidth,bounds.outHeight)/sample>640)sample*=2
            resolver.openInputStream(uri)?.use{BitmapFactory.decodeStream(it,null,BitmapFactory.Options().apply{inSampleSize=sample})}?:return null
        }
        try {
            val scale=minOf(1.0,320.0/max(bitmap.width,bitmap.height))
            val thumb=if(scale<1)Bitmap.createScaledBitmap(bitmap,(bitmap.width*scale).roundToInt().coerceAtLeast(1),(bitmap.height*scale).roundToInt().coerceAtLeast(1),true)else bitmap
            try{return ByteArrayOutputStream().use{out->thumb.compress(Bitmap.CompressFormat.JPEG,82,out);out.toByteArray()}}
            finally{if(thumb!==bitmap)thumb.recycle()}
        }finally{bitmap.recycle()}
    }
}
