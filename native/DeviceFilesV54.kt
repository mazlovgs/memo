import android.content.ContentUris
import android.content.Context
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import android.provider.MediaStore

/** Metadata only. Files are copied into the library only on explicit open/import. */
class DeviceFilesV54(private val context: Context) {
    private val resolver get() = context.contentResolver
    private val allowed = setOf("pdf","jpg","jpeg","png","webp","bmp","gif","tiff","tif","heic","heif","doc","docx","xls","xlsx","ppt","pptx","txt","rtf","csv","odt","ods","odp")
    private fun accepted(name:String)=name.substringAfterLast('.', "").lowercase() in allowed
    private fun row(uri:Uri,name:String,size:Long,modified:Long,source:String)=
        mapOf("uri" to uri.toString(),"name" to name,"size" to size.coerceAtLeast(0),"modified" to modified,"source" to source)
    fun list(includeMedia:Boolean=true):List<Map<String,Any>> {
        val result=linkedMapOf<String,Map<String,Any>>()
        // MediaStore returns only content the platform allows this app to enumerate.
        if(includeMedia)try {
            val volumes=if(Build.VERSION.SDK_INT>=29)MediaStore.getExternalVolumeNames(context) else setOf("external")
            for(volume in volumes){
                val cols=arrayOf("_id","_display_name","_size","date_modified")
                // Images collection is important on scoped-storage Android versions.
                // Keep one metadata row per MediaStore volume/id even if Files also exposes it.
                for(base in (if(Build.VERSION.SDK_INT>=29)listOf(MediaStore.Downloads.getContentUri(volume)) else emptyList())+listOf(MediaStore.Images.Media.getContentUri(volume),MediaStore.Files.getContentUri(volume))){
                    try {
                        resolver.query(base,cols,null,null,"date_modified DESC")?.use { cursor ->
                            var checked=0
                            while(cursor.moveToNext()&&result.size<700&&checked++<4000){
                                val name=cursor.getString(1)?:continue
                                if(!accepted(name))continue
                                val id=cursor.getLong(0)
                                val key="media:$volume:$id"
                                if(result.containsKey(key))continue
                                val uri=ContentUris.withAppendedId(base,id)
                                val readable=try{resolver.openFileDescriptor(uri,"r")?.use{true}?:false}catch(_:Exception){false}
                                if(readable)result[key]=row(uri,name,cursor.getLong(2),cursor.getLong(3)*1000,if(base.toString().contains("/downloads"))"downloads" else "device")
                            }
                        }
                    }catch(_:Exception){}
                }
            }
        }catch(_:Exception){}
        // Saved read-only folder grants survive restarts. Includes cloud providers
        // that offer a document tree; never traverse ungranted roots.
        for(permission in resolver.persistedUriPermissions.filter{it.isReadPermission&&DocumentsContract.isTreeUri(it.uri)}){
            val tree=permission.uri
            val visited=hashSetOf<String>()
            val queue=java.util.ArrayDeque<Pair<String,Int>>()
            queue.add(DocumentsContract.getTreeDocumentId(tree) to 0)
            var seen=0
            while(queue.isNotEmpty()&&result.size<1000&&seen<6000){
                val (id,depth)=queue.removeFirst()
                if(!visited.add(id)||depth>12)continue
                try {
                    val children=DocumentsContract.buildChildDocumentsUriUsingTree(tree,id)
                    
                    val cols=arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID,DocumentsContract.Document.COLUMN_DISPLAY_NAME,DocumentsContract.Document.COLUMN_MIME_TYPE,DocumentsContract.Document.COLUMN_SIZE,DocumentsContract.Document.COLUMN_LAST_MODIFIED)
                    resolver.query(children,cols,null,null,null)?.use{c->
                        while(c.moveToNext()&&result.size<1000&&seen++<6000){
                            val child=c.getString(0)?:continue
                            val name=c.getString(1)?:continue
                            if(c.getString(2)==DocumentsContract.Document.MIME_TYPE_DIR){queue.add(child to depth+1);continue}
                            if(!accepted(name))continue
                            val uri=DocumentsContract.buildDocumentUriUsingTree(tree,child)
                            result[uri.toString()]=row(uri,name,c.getLong(3),c.getLong(4),"folder")
                        }
                    }
                }catch(_:Exception){}
            }
        }
        for(permission in resolver.persistedUriPermissions.filter{it.isReadPermission&&!DocumentsContract.isTreeUri(it.uri)}){
            val uri=permission.uri
            try{
                resolver.query(uri,arrayOf("_display_name","_size"),null,null,null)?.use{c->
                    if(c.moveToFirst()){
                        val name=c.getString(0)?:return@use
                        if(accepted(name))result[uri.toString()]=row(uri,name,c.getLong(1),0,"document")
                    }
                }
            }catch(_:Exception){}
        }
        return result.values.distinctBy{it["uri"]}.sortedByDescending{it["modified"] as Long}
    }
}
