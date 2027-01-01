import java.io.*;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.*;

/** Private, bounded edit journal. Source identity is content-based, not a filename alone.
 * Does not replace the Office source, execute edits, or upload documents. */
public final class OfficeDraftV700 {
    private static final int MAGIC=0x54504437, MAX=2*1024*1024;
    private static final long SOURCE_MAX=300L*1024*1024, STORE_MAX=32L*1024*1024;
    private OfficeDraftV700(){}
    private static String hex(byte[] data){StringBuilder b=new StringBuilder(data.length*2);for(byte v:data)b.append(Character.forDigit((v>>>4)&15,16)).append(Character.forDigit(v&15,16));return b.toString();}
    private static MessageDigest sha()throws Exception{return MessageDigest.getInstance("SHA-256");}
    private static String digest(byte[] data)throws Exception{return hex(sha().digest(data));}
    private static String key(File source)throws Exception{return digest(source.getCanonicalPath().getBytes(StandardCharsets.UTF_8));}
    private static File record(File root,File source)throws Exception{return new File(root,key(source)+".draft");}
    private static String prefix(File source)throws Exception{
        if(!source.isFile()||source.length()<=0||source.length()>SOURCE_MAX||!source.getName().toLowerCase(Locale.ROOT).matches(".*[.](docx|xlsx|pptx)"))throw new IOException("Unsupported draft source");
        return key(source)+":"+source.length()+":"+source.lastModified()+":";
    }
    private static String fingerprint(File source)throws Exception{
        String before=prefix(source);MessageDigest hash=sha();long total=0;
        try(InputStream in=new BufferedInputStream(new FileInputStream(source))){byte[] buf=new byte[65536];int n;while((n=in.read(buf))!=-1){total+=n;if(total>SOURCE_MAX)throw new IOException("Draft source too large");hash.update(buf,0,n);}}
        if(!before.equals(prefix(source))||total!=source.length())throw new IOException("Draft source changed");
        return before+hex(hash.digest());
    }
    private static void validate(File source,String token)throws Exception{
        String p=prefix(source);if(token==null||!token.startsWith(p)||!token.substring(p.length()).matches("[0-9a-f]{64}"))throw new IOException("Draft source changed");
    }
    public static void verifySource(File source,String token)throws Exception{
        if(token==null||!fingerprint(source).equals(token))throw new IOException("Office source changed; reopen before saving");
    }
    private static String[] read(File file)throws Exception{
        if(!file.isFile())return null;
        if(file.length()>MAX+512)throw new IOException("Draft record too large");
        try(DataInputStream in=new DataInputStream(new BufferedInputStream(new FileInputStream(file)))){
            if(in.readInt()!=MAGIC)throw new IOException("Invalid draft record");String token=in.readUTF(),hash=in.readUTF();int n=in.readInt();
            if(n<0||n>MAX)throw new IOException("Invalid draft size");byte[] data=new byte[n];in.readFully(data);
            if(in.read()!=-1||!digest(data).equals(hash))throw new IOException("Invalid draft checksum");
            return new String[]{token,new String(data,StandardCharsets.UTF_8)};
        }
    }
    public static synchronized Map<String,String> open(File root,File source)throws Exception{
        String token=fingerprint(source);String[] saved=read(record(root,source));
        return Map.of("token",token,"payload",saved!=null&&token.equals(saved[0])?saved[1]:"");
    }
    public static synchronized void write(File root,File source,String token,String payload)throws Exception{
        validate(source,token);if(payload==null||payload.length()>MAX)throw new IOException("Draft exceeds limit");
        byte[] data=payload.getBytes(StandardCharsets.UTF_8);if(data.length>MAX)throw new IOException("Draft exceeds limit");
        if(!root.isDirectory()&&!root.mkdirs())throw new IOException("Draft storage unavailable");
        File target=record(root,source);File[] files=root.listFiles();if(files==null)throw new IOException("Draft storage unavailable");long used=0;int count=0;
        for(File f:files){if(f.getName().matches("[0-9a-f]{64}[.]draft")&&!f.equals(target)){used+=f.length();count++;}else if(f.getName().startsWith("draft-")&&f.getName().endsWith(".tmp")&&System.currentTimeMillis()-f.lastModified()>86400000L)f.delete();}
        // Never evict unsaved work silently. Report a failed checkpoint to the editor.
        if(count>=64||used+data.length+512>STORE_MAX)throw new IOException("Draft storage limit reached");
        File temp=File.createTempFile("draft-",".tmp",root);
        try{
            try(FileOutputStream file=new FileOutputStream(temp);DataOutputStream out=new DataOutputStream(file)){
                out.writeInt(MAGIC);out.writeUTF(token);out.writeUTF(digest(data));out.writeInt(data.length);out.write(data);out.flush();file.getFD().sync();
            }
            validate(source,token);
            if(!temp.renameTo(target))throw new IOException("Cannot publish draft checkpoint");
        }finally{temp.delete();}
    }
    public static synchronized void clear(File root,File source,String token)throws Exception{clear(root,source,token,null);}
    public static synchronized boolean clear(File root,File source,String token,String expectedPayload)throws Exception{
        // For the library commit, derive the source fingerprint again; never clear another revision.
        String effective=token==null||token.isEmpty()?fingerprint(source):token;validate(source,effective);
        File file=record(root,source);String[] saved=read(file);
        if(saved==null)return true;
        if(!effective.equals(saved[0])||expectedPayload!=null&&!expectedPayload.equals(saved[1]))return false;
        if(!file.delete())throw new IOException("Cannot clear draft");return true;
    }
    /** Only called after an explicitly requested, authorized deletion of the library source. */
    public static synchronized void purgeDeleted(File root,File source)throws Exception{
        if(source.exists())throw new IOException("Source still exists");
        File file=record(root,source);if(file.exists()&&!file.delete())throw new IOException("Cannot purge draft");
    }
}
