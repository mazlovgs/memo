public class ProbeV713 {
    public static void main(String[] args){
        int[] d=OcrRescueV713.dimensions(Integer.parseInt(args[0]),Integer.parseInt(args[1]),Long.parseLong(args[2]));
        System.out.println(d==null?"unchanged":d[0]+","+d[1]);
    }
}
