import java.util.*;
public class PdfPagePlanTest {
    private static void equal(Object expected,Object actual) {
        if(!Objects.equals(expected,actual))throw new AssertionError("Expected "+expected+" but got "+actual);
    }
    private static void reject(Runnable test) {
        try {test.run();} catch (IllegalArgumentException expected) {return;}
        throw new AssertionError("Expected invalid input to be rejected");
    }
    private static List<List<Integer>> plan(int n,String m,String ranges,int chunk,boolean combine,Integer... pages) {
        return PdfPagePlan.plan(n,m,ranges,chunk,combine,Arrays.asList(pages));
    }
    public static void main(String[] args) throws Exception {
        equal(List.of(List.of(0,1),List.of(4,5)),plan(8,"ranges","1-2, 5–6",0,false));
        equal(List.of(List.of(4,5,0)),plan(8,"ranges","5-6,1",0,true));
        equal(List.of(List.of(0,1,2),List.of(3,4,5),List.of(6,7)),plan(8,"fixed","",3,false));
        equal(List.of(List.of(0),List.of(1),List.of(2)),plan(3,"all","",0,false));
        equal(List.of(List.of(0,3,7)),plan(8,"extract","",0,true,7,0,3));
        equal(List.of(List.of(0),List.of(3),List.of(7)),plan(8,"extract","",0,false,7,0,3));
        equal(List.of(List.of(0,2,4)),plan(5,"remove","",0,false,1,3));
        equal(25,plan(25,"all","",0,false).size());
        equal(1000,plan(1000,"all","",0,false).size());
        for(String bad:List.of("","1,","0","2-1","1-9","1-3,3-4","a","1--2","2147483648")) {
            reject(()->plan(8,"ranges",bad,0,false));
        }
        reject(()->plan(8,"fixed","",0,false));
        reject(()->plan(8,"fixed","",9,false));
        reject(()->plan(3,"remove","",0,false,0,1,2));
        reject(()->plan(5,"extract","",0,false));
        reject(()->plan(5,"extract","",0,false,1,1));
        reject(()->plan(5,"extract","",0,false,5));
        long[] bytes={20,30,40,60,10,40,30,10};
        PdfPagePlan.SizeProbe probe=(a,b)->{
            long total=5;for(int i=a;i<b;i++)total+=bytes[i];return total;
        };
        equal(3,PdfPagePlan.fittingEnd(0,8,100,probe));
        equal(5,PdfPagePlan.fittingEnd(3,8,100,probe));
        equal(8,PdfPagePlan.fittingEnd(5,8,100,probe));
        int start=0,groups=0,covered=0;
        while(start<bytes.length){
            int end=PdfPagePlan.fittingEnd(start,bytes.length,100,probe);
            if(end<=start||probe.bytes(start,end)>100)throw new AssertionError("Size limit exceeded");
            covered+=end-start;start=end;groups++;
        }
        equal(8,covered);equal(3,groups);
        boolean invalid=false;
        try{PdfPagePlan.fittingEnd(3,8,60,probe);}catch(IllegalArgumentException expected){invalid=true;}
        equal(true,invalid);
        System.out.println("PdfPagePlanTest PASS: ranges, fixed, all, extract, remove, measured sizes, 1000 pages.");
    }
}
