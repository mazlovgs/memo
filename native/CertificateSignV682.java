import com.tom_roush.pdfbox.io.MemoryUsageSetting;
import com.tom_roush.pdfbox.pdmodel.PDDocument;
import com.tom_roush.pdfbox.pdmodel.interactive.digitalsignature.PDSignature;
import com.tom_roush.pdfbox.pdmodel.interactive.digitalsignature.SignatureOptions;
import org.bouncycastle.asn1.ASN1InputStream;
import org.bouncycastle.asn1.cms.ContentInfo;
import org.bouncycastle.asn1.cms.SignedData;
import org.bouncycastle.cert.X509CertificateHolder;
import org.bouncycastle.cert.jcajce.JcaCertStore;
import org.bouncycastle.cert.jcajce.JcaX509CertificateConverter;
import org.bouncycastle.cms.*;
import org.bouncycastle.cms.jcajce.*;
import org.bouncycastle.jce.provider.BouncyCastleProvider;
import org.bouncycastle.operator.jcajce.JcaContentSignerBuilder;
import org.bouncycastle.operator.jcajce.JcaDigestCalculatorProviderBuilder;
import java.io.*;
import java.security.*;
import java.security.cert.X509Certificate;
import java.security.cert.Certificate;
import java.security.interfaces.RSAPrivateKey;
import java.security.interfaces.ECPrivateKey;
import java.util.*;

/** Detached CMS signatures. Uses an explicit provider, never changes global Android provider order.
 * Cryptographic integrity is not a trusted signature, qualified signature, or revocation check. */
public final class CertificateSignV682 {
    private static final long MAX_PDF=200L*1024*1024;
    private static final int MAX_CERT=4*1024*1024, MAX_CMS=256*1024;
    private static final Provider BC=new BouncyCastleProvider();
    private CertificateSignV682(){}
    private static void require(boolean good,String message)throws IOException{if(!good)throw new IOException(message);}
    private static byte[] readBounded(InputStream input,int limit)throws IOException{
        ByteArrayOutputStream out=new ByteArrayOutputStream();byte[] buf=new byte[8192];int n;
        while((n=input.read(buf))!=-1){require(out.size()+n<=limit,"Certificate container too large");out.write(buf,0,n);}return out.toByteArray();
    }
    private static void copy(InputStream in,OutputStream out)throws IOException{byte[] b=new byte[32768];int n;while((n=in.read(b))!=-1)out.write(b,0,n);}
    private static String algorithm(PrivateKey key)throws IOException{
        if(key instanceof RSAPrivateKey){require(((RSAPrivateKey)key).getModulus().bitLength()>=2048,"RSA key must be at least 2048 bits");return "SHA256withRSA";}
        if(key instanceof ECPrivateKey){require(((ECPrivateKey)key).getParams().getCurve().getField().getFieldSize()>=256,"EC key must be at least 256 bits");return "SHA256withECDSA";}
        throw new IOException("Only RSA and EC certificate keys are supported");
    }
    private static byte[] cms(InputStream content,PrivateKey key,X509Certificate cert,List<Certificate> chain)throws Exception{
        CMSSignedDataStreamGenerator generator=new CMSSignedDataStreamGenerator();
        generator.addSignerInfoGenerator(new JcaSignerInfoGeneratorBuilder(new JcaDigestCalculatorProviderBuilder().setProvider(BC).build()).build(new JcaContentSignerBuilder(algorithm(key)).setProvider(BC).build(key),cert));
        generator.addCertificates(new JcaCertStore(chain));
        ByteArrayOutputStream output=new ByteArrayOutputStream();
        try(OutputStream stream=generator.open(output,false)){copy(content,stream);}
        return output.toByteArray();
    }
    public static void sign(File source,File target,InputStream pkcs12,char[] password,File scratch)throws Exception{
        require(source.isFile()&&source.length()>0&&source.length()<=MAX_PDF,"Invalid PDF or exceeds 200 MB");
        require(!target.exists()&&!source.getCanonicalFile().equals(target.getCanonicalFile()),"Output must be a new file");
        byte[] container=null;
        try{
            container=readBounded(pkcs12,MAX_CERT);
            KeyStore store=KeyStore.getInstance("PKCS12",BC);store.load(new ByteArrayInputStream(container),password);
            List<String> keys=new ArrayList<>();Enumeration<String> names=store.aliases();while(names.hasMoreElements()){String alias=names.nextElement();if(store.isKeyEntry(alias))keys.add(alias);}
            require(keys.size()==1,"PKCS#12 must contain exactly one signing key");
            String alias=keys.get(0);Key raw=store.getKey(alias,password);require(raw instanceof PrivateKey,"No private signing key");
            PrivateKey key=(PrivateKey)raw;algorithm(key);
            Certificate[] certificates=store.getCertificateChain(alias);require(certificates!=null&&certificates.length>0&&certificates.length<=32&&certificates[0] instanceof X509Certificate,"Certificate chain missing");
            X509Certificate cert=(X509Certificate)certificates[0];cert.checkValidity();
            boolean[] usage=cert.getKeyUsage();require(usage==null||(usage.length>0&&usage[0])||(usage.length>1&&usage[1]),"Certificate does not allow digital signatures");
            try(PDDocument doc=PDDocument.load(source,MemoryUsageSetting.setupTempFileOnly().setTempDir(scratch));SignatureOptions opts=new SignatureOptions()){
                require(!doc.isEncrypted()&&doc.getNumberOfPages()>0&&doc.getSignatureDictionaries().isEmpty(),"Unlock the PDF first; already signed PDFs are not replaced");
                PDSignature signature=new PDSignature();signature.setFilter(PDSignature.FILTER_ADOBE_PPKLITE);signature.setSubFilter(PDSignature.SUBFILTER_ADBE_PKCS7_DETACHED);signature.setName(cert.getSubjectX500Principal().getName());signature.setSignDate(Calendar.getInstance());
                opts.setPreferredSignatureSize(MAX_CMS);
                doc.addSignature(signature,content->{try{return cms(content,key,cert,Arrays.asList(certificates));}catch(Exception e){throw new IOException("CMS signing failed",e);}},opts);
                try(OutputStream out=new FileOutputStream(target)){doc.saveIncremental(out);}
            }
            List<Map<String,Object>> reports=verify(target,scratch);
            require(reports.size()==1&&Boolean.TRUE.equals(reports.get(0).get("integrity"))&&Boolean.TRUE.equals(reports.get(0).get("coversFile")),"Signed PDF did not pass integrity verification");
        }catch(Exception|LinkageError failure){target.delete();throw failure;}
        finally{Arrays.fill(password,'\0');if(container!=null)Arrays.fill(container,(byte)0);}
    }
    private static final class Ranges extends InputStream{
        private final RandomAccessFile file;private final int[] range;private int part=0;private long remaining;
        Ranges(File path,int[] r)throws IOException{file=new RandomAccessFile(path,"r");range=r;file.seek(r[0]);remaining=r[1];}
        public int read(byte[] b,int off,int len)throws IOException{if(len==0)return 0;if(remaining==0){if(part==2)return -1;part=2;file.seek(range[2]);remaining=range[3];}if(remaining==0)return -1;int n=file.read(b,off,(int)Math.min(len,remaining));if(n<0)throw new EOFException();remaining-=n;return n;}
        public int read()throws IOException{byte[] b=new byte[1];return read(b,0,1)<0?-1:b[0]&255;}
        public void close()throws IOException{file.close();}
    }
    public static List<Map<String,Object>> verify(File pdf,File scratch)throws Exception{
        require(pdf.isFile()&&pdf.length()>0&&pdf.length()<=MAX_PDF+MAX_CMS*3L,"Invalid PDF or exceeds verification limit");
        List<Map<String,Object>> reports=new ArrayList<>();
        try(PDDocument doc=PDDocument.load(pdf,MemoryUsageSetting.setupTempFileOnly().setTempDir(scratch))){
            require(!doc.isEncrypted(),"Unlock the document first");
            List<PDSignature> signatures=doc.getSignatureDictionaries();require(signatures.size()<=32,"Too many signatures to verify");
            for(PDSignature sig:signatures){
                Map<String,Object> info=new LinkedHashMap<>();info.put("integrity",false);info.put("coversFile",false);info.put("certificateCurrent",false);info.put("trustChecked",false);String type=sig.getSubFilter();info.put("type",type==null?"":type);reports.add(info);
                try{
                    require("adbe.pkcs7.detached".equals(type)||"ETSI.CAdES.detached".equals(type),"Unsupported signature format");
                    int[] r=sig.getByteRange();require(r!=null&&r.length==4&&r[0]==0&&r[1]>0&&r[2]>r[1]&&r[3]>=0&&(long)r[2]+r[3]<=pdf.length()&&r[2]-r[1]<=MAX_CMS*2+32,"Invalid ByteRange");
                    info.put("coversFile",(long)r[2]+r[3]==pdf.length());
                    // The excluded bytes must be exactly a hexadecimal PDF Contents string.
                    byte[] gap=new byte[r[2]-r[1]];try(RandomAccessFile f=new RandomAccessFile(pdf,"r")){f.seek(r[1]);f.readFully(gap);}
                    String hex=new String(gap,java.nio.charset.StandardCharsets.US_ASCII);require(hex.startsWith("<")&&hex.endsWith(">"),"Invalid signature contents gap");
                    hex=hex.substring(1,hex.length()-1).replaceAll("[\\t\\n\\r\\f ]","");require(hex.length()%2==0&&hex.matches("[0-9a-fA-F]+"),"Invalid hex signature");
                    byte[] encoded=new byte[hex.length()/2];for(int i=0;i<encoded.length;i++)encoded[i]=(byte)Integer.parseInt(hex.substring(i*2,i*2+2),16);
                    ContentInfo content;try(ASN1InputStream asn=new ASN1InputStream(encoded)){content=ContentInfo.getInstance(asn.readObject());}
                    require(SignedData.getInstance(content.getContent()).getEncapContentInfo().getContent()==null,"Only detached CMS is supported");
                    // Match the exact PDF signature dictionary contents, not any arbitrary excluded hex string.
                    require(Arrays.equals(encoded,sig.getContents()),"Signature contents mismatch");
                    try(Ranges stream=new Ranges(pdf,r)){
                        CMSSignedDataParser parser=new CMSSignedDataParser(new JcaDigestCalculatorProviderBuilder().setProvider(BC).build(),new CMSTypedStream(stream),content.getEncoded());
                        try{
                            parser.getSignedContent().drain();Collection<SignerInformation> signers=parser.getSignerInfos().getSigners();require(signers.size()==1,"Expected one CMS signer");
                            SignerInformation signer=signers.iterator().next();Collection<X509CertificateHolder> matches=parser.getCertificates().getMatches(signer.getSID());require(matches.size()==1,"Signer certificate missing or ambiguous");
                            X509CertificateHolder holder=matches.iterator().next();X509Certificate cert=new JcaX509CertificateConverter().setProvider(BC).getCertificate(holder);
                            info.put("subject",cert.getSubjectX500Principal().getName());info.put("issuer",cert.getIssuerX500Principal().getName());
                            try{cert.checkValidity();info.put("certificateCurrent",true);}catch(Exception ignored){}
                            info.put("integrity",signer.verify(new JcaSimpleSignerInfoVerifierBuilder().setProvider(BC).build(holder)));
                        }finally{parser.close();}
                    }
                }catch(Exception failure){info.put("error",failure.getClass().getSimpleName());}
            }
        }return reports;
    }
}
