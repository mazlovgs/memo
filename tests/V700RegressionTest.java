import java.io.*;
import java.nio.file.Files;
import java.util.*;
import java.util.zip.*;

public final class V700RegressionTest {
 static void ok(boolean b,String msg){if(!b)throw new AssertionError(msg);}
 @SuppressWarnings("unchecked") static List<Map<String,Object>> images(File f)throws Exception{return (List<Map<String,Object>>)OfficeEditorV679.preview(f,false).get(0).getOrDefault("inlineObjects",List.of());}
 static Map<String,Object> image(File f,String id)throws Exception{return images(f).stream().filter(x->id.equals(x.get("id"))).findFirst().orElseThrow();}
 static Map<String,byte[]> entries(File f)throws Exception{Map<String,byte[]> out=new HashMap<>();try(ZipFile z=new ZipFile(f)){for(ZipEntry e:Collections.list(z.entries()))try(InputStream in=z.getInputStream(e)){out.put(e.getName(),in.readAllBytes());}}return out;}
 static void sameExcept(File before,File after,Set<String> except)throws Exception{
  var a=entries(before);var b=entries(after);ok(a.keySet().equals(b.keySet()),"unchanged ZIP inventory");
  for(String k:a.keySet())if(!except.contains(k))ok(Arrays.equals(a.get(k),b.get(k)),"unrelated entry preserved: "+k);
 }
 public static void main(String[] args)throws Exception{
  File dir=new File(args[0]);dir.mkdirs();V695RegressionTest.main(new String[]{dir.getAbsolutePath()});
  File original=new File(dir,"alkmene695.xlsx"),target=new File(dir,"crop700.xlsx");var img=images(original).get(0);String part=(String)img.get("drawingPart"),id=(String)img.get("id");
  byte[] before=Files.readAllBytes(original.toPath());
  OfficeEditorV679.save(original,target,Map.of(part,Map.of(id,"2,1,3,4,125,175,90,10000,15000,20000,25000")));
  var edited=image(target,id);ok(edited.get("cropV700").equals(List.of(10000,15000,20000,25000)),"native crop preview roundtrip");ok(((Number)edited.get("rotation")).doubleValue()==90,"rotation preserved");
  sameExcept(original,target,Set.of(part));ok(Arrays.equals(before,Files.readAllBytes(original.toPath())),"original unchanged");
  File moved=new File(dir,"crop700-moved.xlsx");OfficeEditorV679.save(target,moved,Map.of(part,Map.of(id,"3,2,0,0,125,175,90")));ok(image(moved,id).get("cropV700").equals(edited.get("cropV700")),"legacy geometry edit preserves crop");
  File reset=new File(dir,"crop700-reset.xlsx");OfficeEditorV679.save(moved,reset,Map.of(part,Map.of(id,"3,2,0,0,125,175,90,0,0,0,0")));ok(image(reset,id).get("cropV700").equals(List.of(0,0,0,0)),"reset crop");sameExcept(original,reset,Set.of(part));
  for(String bad:List.of("2,1,3,4,125,175,90,-1,0,0,0","2,1,3,4,125,175,90,80000,0,30000,0","2,1,3,4,125,175,90,0,0,0,90001")){
   File fail=new File(dir,"bad-crop.xlsx");try{OfficeEditorV679.save(original,fail,Map.of(part,Map.of(id,bad)));throw new AssertionError("invalid crop accepted");}catch(IOException expected){ok(!fail.exists(),"failed edit leaves no target");}
  }
  var sheet=OfficeEditorV679.preview(original,false).get(0);String sheetPart=(String)sheet.get("part");
  @SuppressWarnings("unchecked") var cells=(List<Map<String,Object>>)sheet.get("items");
  var textCell=cells.stream().filter(c->c.get("text") instanceof String&&!((String)c.get("text")).isBlank()).findFirst().orElseThrow();String ref=(String)textCell.get("id");
  File format=new File(dir,"format700.xlsx");OfficeEditorV679.save(original,format,Map.of(sheetPart,Map.of(ref+"@wrap","false",ref+"@borders","15")));
  var formatted=OfficeEditorV679.preview(format,false).get(0);
  @SuppressWarnings("unchecked") var fcells=(List<Map<String,Object>>)formatted.get("items");
  @SuppressWarnings("unchecked") var fstyles=(List<Map<String,Object>>)formatted.get("styles");
  var editedCell=fcells.stream().filter(c->ref.equals(c.get("id"))).findFirst().orElseThrow();
  var style=fstyles.get(((Number)editedCell.get("style")).intValue());ok(Boolean.FALSE.equals(style.get("wrap"))&&Integer.valueOf(15).equals(style.get("borders")),"wrap and borders reopened");
  ok(textCell.get("text").equals(editedCell.get("text")),"style edit preserves text");
  for(var c:cells)if(!ref.equals(c.get("id")))ok(fcells.stream().anyMatch(x->Objects.equals(x.get("id"),c.get("id"))&&Objects.equals(x.get("text"),c.get("text"))&&Objects.equals(x.get("style"),c.get("style"))),"other cells preserved");
  sameExcept(original,format,Set.of(sheetPart,"xl/styles.xml"));
  File restyle=new File(dir,"format700-reset.xlsx");OfficeEditorV679.save(format,restyle,Map.of(sheetPart,Map.of(ref+"@wrap","true",ref+"@borders","0")));
  var back=OfficeEditorV679.preview(restyle,false).get(0);
  @SuppressWarnings("unchecked") var bcells=(List<Map<String,Object>>)back.get("items");
  @SuppressWarnings("unchecked") var bstyles=(List<Map<String,Object>>)back.get("styles");
  var bcell=bcells.stream().filter(c->ref.equals(c.get("id"))).findFirst().orElseThrow();var bs=bstyles.get(((Number)bcell.get("style")).intValue());
  ok(Boolean.TRUE.equals(bs.get("wrap"))&&Integer.valueOf(0).equals(bs.get("borders")),"wrap/border reset");
  File badStyle=new File(dir,"invalid-style.xlsx");try{OfficeEditorV679.save(original,badStyle,Map.of(sheetPart,Map.of(ref+"@borders","16")));throw new AssertionError("invalid border accepted");}catch(IOException expected){ok(!badStyle.exists(),"invalid style atomic failure");}
  File root=new File(dir,"drafts");String token=OfficeDraftV700.open(root,original).get("token");String edits="{\"xl/worksheets/sheet1.xml\":{\"A1\":\"Synthetic checkpoint\"}}";
  OfficeDraftV700.write(root,original,token,edits);ok(OfficeDraftV700.open(root,original).get("payload").equals(edits),"restore checkpoint");
  String second=edits.replace("checkpoint","second");OfficeDraftV700.write(root,original,token,second);ok(OfficeDraftV700.open(root,original).get("payload").equals(second),"atomic replacement");
  try{OfficeDraftV700.write(root,original,token,"x".repeat(2*1024*1024+1));throw new AssertionError("oversized draft accepted");}catch(IOException expected){ok(OfficeDraftV700.open(root,original).get("payload").equals(second),"previous draft intact");}
  // Replacing contents while keeping name, length and mtime must not restore old edits.
  File revision=new File(dir,"revision.xlsx");Files.write(revision.toPath(),before);String rev=OfficeDraftV700.open(root,revision).get("token");OfficeDraftV700.write(root,revision,rev,edits);long mtime=revision.lastModified();byte[] replacement=before.clone();replacement[replacement.length/2]^=1;Files.write(revision.toPath(),replacement);ok(revision.setLastModified(mtime),"fixture timestamp");ok(OfficeDraftV700.open(root,revision).get("payload").isEmpty(),"content hash rejects replaced source");
  ok(!OfficeDraftV700.clear(root,original,token,edits),"older save receipt must not erase newer draft");
  ok(OfficeDraftV700.open(root,original).get("payload").equals(second),"newer checkpoint preserved");
  try{OfficeDraftV700.verifySource(revision,rev);throw new AssertionError("stale source saved");}catch(IOException expected){}
  OfficeDraftV700.verifySource(original,token);
  ok(OfficeDraftV700.clear(root,original,token,second),"matching save receipt");ok(OfficeDraftV700.open(root,original).get("payload").isEmpty(),"explicit clear");
  ok(Arrays.equals(before,Files.readAllBytes(original.toPath())),"journal never modifies source");
  ok(revision.delete(),"delete revision fixture");OfficeDraftV700.purgeDeleted(root,revision);ok(root.listFiles().length==0,"deleted source draft purged");
  System.out.println("V700 PASS — real DrawingML crop/move/reset and media integrity, wrap/border style roundtrip, private draft checkpoint, invalid edits, changed source and explicit clear");
 }
}
