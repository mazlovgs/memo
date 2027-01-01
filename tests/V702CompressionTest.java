import java.util.*;
import java.io.*;
import java.util.zip.*;
public class V702CompressionTest {
 public static void main(String[] args)throws Exception {
  int w=128,h=128;int[] p=new int[w*h];
  Arrays.fill(p,0xffffffff);for(int y=20;y<100;y+=8)for(int x=12;x<110;x++)p[y*w+x]=0xff000000;
  if(CompressionPolicyV702.photo(p,w,h))throw new AssertionError("text classified photo");
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=0xff000000|((x<64?255:0)<<16)|((y<64?255:0)<<8);
  if(CompressionPolicyV702.photo(p,w,h))throw new AssertionError("flat graphic classified photo");
  Random r=new Random(42);for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int a=70+(int)(45*Math.sin(x*.15)+25*Math.cos(y*.11))+r.nextInt(35);int b=115+(int)(45*Math.cos(x*.12)+30*Math.sin(y*.15))+r.nextInt(35);int c=150+(int)(40*Math.sin((x+y)*.11))+r.nextInt(40);
   p[y*w+x]=0xff000000|(Math.max(0,Math.min(255,a))<<16)|(Math.max(0,Math.min(255,b))<<8)|Math.max(0,Math.min(255,c));
  }
  if(!CompressionPolicyV702.photo(p,w,h))throw new AssertionError("color test image rejected");
  p[0]=0;if(CompressionPolicyV702.photo(p,w,h))throw new AssertionError("alpha image accepted");
  byte[] data=new byte[1<<20];for(int i=0;i<data.length;i++)data[i]=(byte)(i%31);
  byte[] encoded=CompressionPolicyV702.deflate(data);byte[] decoded;
  try(InputStream in=new InflaterInputStream(new ByteArrayInputStream(encoded))){decoded=in.readAllBytes();}
  if(!Arrays.equals(data,decoded)||encoded.length>=data.length)throw new AssertionError("lossless mismatch");
  if(CompressionPolicyV702.knownSrgb(new byte[128]))throw new AssertionError("unknown ICC accepted");
  if(!CompressionPolicyV702.knownSrgb(java.nio.file.Files.readAllBytes(java.nio.file.Paths.get("native/srgb-v2.icc"))))throw new AssertionError("known ICC rejected");
  if(!CompressionPolicyV702.sameBytes(new ByteArrayInputStream(data),new ByteArrayInputStream(data),data.length))throw new AssertionError("exact duplicate missed");
  byte[] other=data.clone();other[other.length-1]^=1;
  if(CompressionPolicyV702.sameBytes(new ByteArrayInputStream(data),new ByteArrayInputStream(other),data.length))throw new AssertionError("distinct images merged");
  if(CompressionPolicyV702.digest(new ByteArrayInputStream(data),data.length).equals(CompressionPolicyV702.digest(new ByteArrayInputStream(other),other.length)))throw new AssertionError("different hashes expected");
  System.out.println("V702 conservative photo policy, ICC allowlist and exact Deflate roundtrip PASS");
 }
}
