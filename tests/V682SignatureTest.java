import org.apache.pdfbox.pdmodel.*;
import org.apache.pdfbox.pdmodel.common.PDRectangle;
import org.apache.pdfbox.pdmodel.encryption.*;
import org.bouncycastle.asn1.x500.X500Name;
import org.bouncycastle.cert.jcajce.*;
import org.bouncycastle.jce.provider.BouncyCastleProvider;
import org.bouncycastle.operator.jcajce.JcaContentSignerBuilder;
import java.io.*;
import java.nio.file.*;
import java.math.BigInteger;
import java.security.*;
import java.security.cert.X509Certificate;
import java.util.*;
public class V682SignatureTest{
 static void require(boolean good,String m){if(!good)throw new AssertionError(m);}
 public static void main(String[] args)throws Exception{
  File dir=Files.createTempDirectory("v682sig").toFile();File src=new File(dir,"original.pdf"),dst=new File(dir,"signed.pdf");
  try(PDDocument doc=new PDDocument()){doc.addPage(new PDPage(PDRectangle.A4));doc.getDocumentInformation().setTitle("TOSPIK ORIGINAL");doc.save(src);}
  Provider bc=new BouncyCastleProvider();KeyPairGenerator generator=KeyPairGenerator.getInstance("RSA",bc);generator.initialize(2048);KeyPair kp=generator.generateKeyPair();
  Date now=new Date();X500Name name=new X500Name("CN=Local test identity");
  X509Certificate cert=new JcaX509CertificateConverter().setProvider(bc).getCertificate(new JcaX509v3CertificateBuilder(name,BigInteger.valueOf(1234),new Date(now.getTime()-86400000),new Date(now.getTime()+86400000),name,kp.getPublic()).build(new JcaContentSignerBuilder("SHA256withRSA").setProvider(bc).build(kp.getPrivate())));
  char[] pass="fixture-password".toCharArray();KeyStore store=KeyStore.getInstance("PKCS12",bc);store.load(null,pass);store.setKeyEntry("fixture",kp.getPrivate(),pass,new java.security.cert.Certificate[]{cert});ByteArrayOutputStream buf=new ByteArrayOutputStream();store.store(buf,pass);
  byte[] before=Files.readAllBytes(src.toPath());CertificateSignV682.sign(src,dst,new ByteArrayInputStream(buf.toByteArray()),pass.clone(),dir);
  require(Arrays.equals(before,Files.readAllBytes(src.toPath())),"Original modified");
  List<Map<String,Object>> good=CertificateSignV682.verify(dst,dir);System.out.println(good);require(good.size()==1&&Boolean.TRUE.equals(good.get(0).get("integrity"))&&Boolean.TRUE.equals(good.get(0).get("coversFile"))&&!Boolean.TRUE.equals(good.get(0).get("trustChecked")),"Valid detached CMS and full coverage");
  byte[] signed=Files.readAllBytes(dst.toPath());String content=new String(signed,java.nio.charset.StandardCharsets.ISO_8859_1);int i=content.indexOf("TOSPIK ORIGINAL");require(i>=0,"test mutation marker");signed[i]='X';File tampered=new File(dir,"tampered.pdf");Files.write(tampered.toPath(),signed);require(!Boolean.TRUE.equals(CertificateSignV682.verify(tampered,dir).get(0).get("integrity")),"Tampering must fail");
  File appended=new File(dir,"appended.pdf");Files.copy(dst.toPath(),appended.toPath());Files.write(appended.toPath(),new byte[]{10,32},StandardOpenOption.APPEND);require(!Boolean.TRUE.equals(CertificateSignV682.verify(appended,dir).get(0).get("coversFile")),"Append must not be reported as current coverage");
  File wrong=new File(dir,"wrong.pdf");try{CertificateSignV682.sign(src,wrong,new ByteArrayInputStream(buf.toByteArray()),"wrong".toCharArray(),dir);throw new AssertionError("Bad password accepted");}catch(IOException|GeneralSecurityException expected){}require(!wrong.exists(),"Bad password output");
  File encrypted=new File(dir,"encrypted.pdf");try(PDDocument doc=PDDocument.load(src)){StandardProtectionPolicy pol=new StandardProtectionPolicy("owner123","user123",new AccessPermission());pol.setEncryptionKeyLength(256);pol.setPreferAES(true);doc.protect(pol);doc.save(encrypted);}try(PDDocument doc=PDDocument.load(encrypted,"owner123")){require(doc.isEncrypted()&&doc.getNumberOfPages()==1,"AES-256 regression");}
  System.out.println("V682 signed PDF, tampering, unsigned suffix, password and AES-256 PASS");
 }
}
