import java.io.*;
import java.nio.file.*;
import java.util.*;
public class V714ScanRecoveryTest {
 static void ok(boolean b,String s){if(!b)throw new AssertionError(s);}
 static void fails(Action a)throws Exception{try{a.run();}catch(IOException e){return;}throw new AssertionError("Expected rejection");}
 interface Action{void run()throws Exception;}
 public static void main(String[] args)throws Exception{
  Path tmp=Files.createTempDirectory("scan-recovery714-");try{
   File cache=Files.createDirectory(tmp.resolve("scans")).toFile(), root=tmp.resolve("private").toFile();List<File> allowed=List.of(cache);
   File a=new File(cache,"a.jpg"),b=new File(cache,"b.png"),other=tmp.resolve("outside.jpg").toFile();Files.write(a.toPath(),new byte[]{1,2,3});Files.write(b.toPath(),new byte[]{4,5,6});Files.write(other.toPath(),new byte[]{7});
   ok(ScanRecoveryV714.read(root).isEmpty(),"initial empty");
   ScanRecoveryV714.write(root,allowed,"first",List.of(a.getPath(),b.getPath(),a.getPath()));Map<String,Object> first=ScanRecoveryV714.read(root);ok(first.get("payload").equals("first"),"payload");Map<?,?> refs=(Map<?,?>)first.get("paths");ok(refs.size()==2,"dedup path");File copy=new File((String)refs.get(a.getPath()));ok(Arrays.equals(Files.readAllBytes(copy.toPath()),new byte[]{1,2,3}),"media preserved");
   fails(()->ScanRecoveryV714.write(root,allowed,"bad",List.of(a.getPath(),other.getPath())));ok(ScanRecoveryV714.read(root).get("payload").equals("first"),"failed write retains prior");
   Files.delete(a.toPath());Files.delete(b.toPath());ok(ScanRecoveryV714.read(root).equals(first),"cache purge recovery");
   ScanRecoveryV714.write(root,allowed,"second",List.of(copy.getPath()));ok(ScanRecoveryV714.read(root).get("payload").equals("second"),"restored source recheckpoint");ok(new File(root,"media").list().length==2,"undo media retained until clear");
   Files.write(copy.toPath(),new byte[]{9,9,9});fails(()->ScanRecoveryV714.read(root));ScanRecoveryV714.clear(root);ok(ScanRecoveryV714.read(root).isEmpty(),"discard corrupt snapshot");ok(other.isFile(),"outside untouched");
   System.out.println("V714 scan recovery atomic checkpoint, private media, cache purge, rejection and clear PASS");
  }finally{try(var walk=Files.walk(tmp)){for(Path p:walk.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(p);}}
 }
}
