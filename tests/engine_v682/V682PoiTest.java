import org.apache.poi.hssf.usermodel.HSSFWorkbook;
import org.apache.poi.ss.usermodel.*;
import java.io.*;import java.nio.file.*;import java.util.*;
public class V682PoiTest{
 public static void main(String[] args)throws Exception{
  File file=Files.createTempFile("tospik-legacy", ".xls").toFile();
  try(HSSFWorkbook book=new HSSFWorkbook()){
    Sheet sheet=book.createSheet("Veri");sheet.setColumnWidth(2,20*256);Row r=sheet.createRow(0);r.createCell(0).setCellValue("Ölçü / Größe");r.createCell(2).setCellValue(12.5);CellStyle st=book.createCellStyle();st.setDataFormat(book.createDataFormat().getFormat("0.00"));r.getCell(2).setCellStyle(st);r.createCell(3).setCellFormula("C1*2");book.getCreationHelper().createFormulaEvaluator().evaluateFormulaCell(r.getCell(3));sheet.createRow(2).createCell(1).setCellValue(true);book.createSheet("Second").createRow(0).createCell(0).setCellValue("Test");try(FileOutputStream f=new FileOutputStream(file)){book.write(f);}
  }
  List<OfficeDocuments.Worksheet> read=PoiLegacyV682.read(file);
  if(read.size()!=2||!read.get(0).rows.get(0).equals(Arrays.asList("Ölçü / Größe","","12.50","25"))||!read.get(0).rows.get(1).equals(Arrays.asList("","","",""))||!read.get(0).rows.get(2).get(1).equals("TRUE")||read.get(0).widths.get(2)!=20.0)throw new AssertionError(read.get(0).rows.toString());
  System.out.println("Actual BIFF8 XLS: unicode, cached formula, decimal format, blank row, width and multiple sheets PASS");
 }
}
