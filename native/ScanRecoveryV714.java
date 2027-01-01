import java.io.*;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.*;

/** One local, explicitly recoverable reviewed scan session. Immutable media and atomic
 * manifest publication keep the previous checkpoint intact on failure. No backup/upload. */
public final class ScanRecoveryV714 {
    private static final int MAGIC=0x54534337, MAX_STATE=2*1024*1024, MAX_FILES=600;
    private static final long MAX_MEDIA=256L*1024*1024, MAX_FILE=40L*1024*1024;
    private ScanRecoveryV714(){}
    private static String hex(byte[] data){StringBuilder b=new StringBuilder();for(byte v:data)b.append(Character.forDigit((v>>>4)&15,16)).append(Character.forDigit(v&15,16));return b.toString();}
    private static MessageDigest sha()throws Exception{return MessageDigest.getInstance("SHA-256");}
    private static boolean inside(File f,File dir)throws IOException{return f.getCanonicalPath().startsWith(dir.getCanonicalPath()+File.separator);}
    private static void mkdir(File d)throws IOException{if(!d.isDirectory()&&!d.mkdirs())throw new IOException("Scan draft storage unavailable");}
    private static String hash(File f)throws Exception{MessageDigest d=sha();long total=0;try(InputStream in=new BufferedInputStream(new FileInputStream(f))){byte[] b=new byte[65536];int n;while((n=in.read(b))!=-1){total+=n;if(total>MAX_FILE)throw new IOException("Scan image exceeds limit");d.update(b,0,n);}}return hex(d.digest());}
    private static void checkBlob(File f,File dir)throws Exception{
        if(!inside(f,dir)||!f.isFile()||f.length()<=0||f.length()>MAX_FILE||!f.getName().matches("[0-9a-f]{64}[.](jpg|jpeg|png|webp|bmp|heic|heif|img)"))throw new IOException("Missing scan draft media");
    }
    public static synchronized Map<String,Object> read(File root)throws Exception{
        File state=new File(root,"session.bin");if(!state.exists())return Collections.emptyMap();
        if(!state.isFile()||state.length()>MAX_STATE+4L*1024*1024)throw new IOException("Invalid scan draft manifest");
        try(DataInputStream in=new DataInputStream(new BufferedInputStream(new FileInputStream(state)))){
            if(in.readInt()!=MAGIC)throw new IOException("Invalid scan draft version");String checksum=in.readUTF();int n=in.readInt();if(n<=0||n>MAX_STATE)throw new IOException("Invalid scan draft size");byte[] data=new byte[n];in.readFully(data);if(!hex(sha().digest(data)).equals(checksum))throw new IOException("Invalid scan draft checksum");
            int count=in.readInt();if(count<=0||count>MAX_FILES)throw new IOException("Invalid scan draft media count");Map<String,String> paths=new LinkedHashMap<>();File dir=new File(root,"media");Set<File> verified=new HashSet<>();
            for(int i=0;i<count;i++){String key=in.readUTF(),name=in.readUTF();File f=new File(dir,name);checkBlob(f,dir);if(verified.add(f)&&!hash(f).equals(name.substring(0,64)))throw new IOException("Corrupt scan draft media");if(paths.put(key,f.getAbsolutePath())!=null)throw new IOException("Duplicate scan draft entry");}
            if(in.read()!=-1)throw new IOException("Trailing scan draft data");Map<String,Object> result=new LinkedHashMap<>();result.put("payload",new String(data,StandardCharsets.UTF_8));result.put("paths",paths);return result;
        }
    }
    public static synchronized void write(File root,List<File> allowed,String payload,List<String> files)throws Exception{
        if(payload==null||payload.length()>MAX_STATE)throw new IOException("Scan draft exceeds limit");byte[] data=payload.getBytes(StandardCharsets.UTF_8);if(data.length==0||data.length>MAX_STATE)throw new IOException("Scan draft exceeds limit");
        Set<String> unique=new LinkedHashSet<>(files);if(unique.isEmpty()||unique.size()>MAX_FILES)throw new IOException("Scan draft media count exceeds limit");mkdir(root);File dir=new File(root,"media");mkdir(dir);long used=0;File[] existing=dir.listFiles();if(existing==null)throw new IOException("Scan draft storage unavailable");
        // Unpublished temp files cannot be referenced by a committed manifest.
        for(File f:existing){if(f.getName().startsWith("incoming-")&&f.getName().endsWith(".tmp")){if(!f.delete())used+=f.length();}else used+=f.length();}
        Map<String,String> refs=new LinkedHashMap<>();List<File> created=new ArrayList<>();File manifest=null;boolean committed=false;
        try{
            for(String key:unique){if(key==null||key.length()>4096)throw new IOException("Invalid scan draft path");File f=new File(key).getCanonicalFile();boolean permitted=inside(f,dir);for(File a:allowed)permitted|=inside(f,a);if(!permitted||!f.isFile()||f.length()<=0||f.length()>MAX_FILE)throw new IOException("Invalid scan draft source");
                String ext=f.getName().replaceFirst("^.*[.]","").toLowerCase(Locale.ROOT);if(!ext.matches("jpg|jpeg|png|webp|bmp|heic|heif|img"))ext="img";
                if(inside(f,dir)){checkBlob(f,dir);if(!hash(f).equals(f.getName().substring(0,64)))throw new IOException("Corrupt scan draft source");refs.put(key,f.getName());continue;}
                File temp=File.createTempFile("incoming-",".tmp",dir);try{
                    long size=f.length(),modified=f.lastModified(),total=0;MessageDigest digest=sha();
                    try(InputStream in=new BufferedInputStream(new FileInputStream(f));FileOutputStream out=new FileOutputStream(temp)){byte[] b=new byte[65536];int n;while((n=in.read(b))!=-1){total+=n;if(total>MAX_FILE)throw new IOException("Scan image exceeds limit");digest.update(b,0,n);out.write(b,0,n);}out.getFD().sync();}
                    if(total!=size||f.length()!=size||f.lastModified()!=modified)throw new IOException("Scan image changed during checkpoint");String name=hex(digest.digest())+"."+ext;File target=new File(dir,name);
                    if(target.exists()){checkBlob(target,dir);if(target.length()!=total||!hash(target).equals(name.substring(0,64)))throw new IOException("Corrupt existing scan draft media");}
                    else{if(used+total>MAX_MEDIA)throw new IOException("Scan draft storage limit reached");if(!temp.renameTo(target))throw new IOException("Cannot publish scan draft media");created.add(target);used+=total;}
                    refs.put(key,name);
                }finally{temp.delete();}
            }
            manifest=File.createTempFile("manifest-",".tmp",root);
            try(FileOutputStream file=new FileOutputStream(manifest);DataOutputStream out=new DataOutputStream(file)){out.writeInt(MAGIC);out.writeUTF(hex(sha().digest(data)));out.writeInt(data.length);out.write(data);out.writeInt(refs.size());for(Map.Entry<String,String> e:refs.entrySet()){out.writeUTF(e.getKey());out.writeUTF(e.getValue());}out.flush();file.getFD().sync();}
            if(!manifest.renameTo(new File(root,"session.bin")))throw new IOException("Cannot publish scan checkpoint");committed=true;
            // Keep earlier media until explicit clear: the active review may still
            // reference it for undo or a queued checkpoint. Storage remains bounded.
        }finally{if(manifest!=null)manifest.delete();if(!committed)for(File f:created)f.delete();}
    }
    public static synchronized void clear(File root)throws Exception{
        File state=new File(root,"session.bin");if(state.exists()&&!state.delete())throw new IOException("Cannot remove scan checkpoint");
        File dir=new File(root,"media");File[] files=dir.listFiles();if(files!=null)for(File f:files){if(!inside(f,dir)||!f.delete())throw new IOException("Cannot remove scan draft media");}dir.delete();
        File[] leftovers=root.listFiles();if(leftovers!=null)for(File f:leftovers)if(f.getName().startsWith("manifest-")&&f.getName().endsWith(".tmp"))f.delete();
    }
}
