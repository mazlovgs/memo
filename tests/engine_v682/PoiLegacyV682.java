import org.apache.poi.hssf.usermodel.HSSFWorkbook;
import org.apache.poi.ss.usermodel.*;
import org.apache.poi.poifs.filesystem.FileMagic;
import java.io.*;
import java.util.*;

/** Legacy BIFF8 is not an OOXML ZIP; use POI only for its distinct binary format ability.
 * Formula cells use stored results: no external links, macros or formula execution. */
public final class PoiLegacyV682 {
    private PoiLegacyV682(){}
    public static boolean isLegacy(File f)throws IOException{
        try(InputStream in=new BufferedInputStream(new FileInputStream(f))){return FileMagic.valueOf(in)==FileMagic.OLE2;}
    }
    public static List<OfficeDocuments.Worksheet> read(File f)throws Exception{
        if(!f.isFile()||f.length()<1||f.length()>32L*1024*1024)throw new IOException("XLS file limit: 32 MB");
        if(!isLegacy(f))throw new IOException("Not a binary XLS workbook");
        List<OfficeDocuments.Worksheet> sheets=new ArrayList<>();int total=0;
        try(HSSFWorkbook book=new HSSFWorkbook(new BufferedInputStream(new FileInputStream(f)))){
            if(book.getNumberOfSheets()>100)throw new IOException("XLS sheet limit: 100");
            DataFormatter formatter=new DataFormatter(Locale.ROOT);formatter.setUseCachedValuesForFormulaCells(true);
            for(Sheet sheet:book){
                int last=sheet.getLastRowNum();if(last>10000)throw new IOException("XLS row limit: 10,001");
                int columns=1;for(Row row:sheet){if(row.getLastCellNum()>columns)columns=row.getLastCellNum();}
                if(columns>256)throw new IOException("XLS column limit: 256");
                if((long)(last+1)*columns>50000-total)throw new IOException("XLS cell limit: 50,000");
                total+=(last+1)*columns;
                List<List<String>> rows=new ArrayList<>();Map<Integer,Double> widths=new HashMap<>();
                for(int c=0;c<columns;c++)widths.put(c,sheet.getColumnWidth(c)/256.0);
                for(int r=0;r<=last;r++){
                    Row row=sheet.getRow(r);List<String> values=new ArrayList<>();
                    for(int c=0;c<columns;c++){
                        Cell cell=row==null?null:row.getCell(c,Row.MissingCellPolicy.RETURN_BLANK_AS_NULL);
                        values.add(cell==null?"":formatter.formatCellValue(cell));
                    }rows.add(values);
                }
                sheets.add(new OfficeDocuments.Worksheet(sheet.getSheetName(),rows,widths));
            }
        }
        if(sheets.isEmpty())throw new IOException("XLS contains no sheets");return sheets;
    }
}
