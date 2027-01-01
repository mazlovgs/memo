import kotlin.math.hypot

/** Image-normalized, clockwise convex quadrilateral shared by count routing and ROI. */
object CountQuadV712 {
    data class P(val x:Double,val y:Double)
    fun rectangle(r:List<Double>)=listOf(P(r[0],r[1]),P(r[2],r[1]),P(r[2],r[3]),P(r[0],r[3]))
    fun parse(raw:List<*>, fallback:List<P>):List<P> {
        if(raw.isEmpty()){require(valid(fallback));return fallback}
        require(raw.size==8){"Invalid selection geometry."}
        val n=raw.map{(it as? Number)?.toDouble()?.takeIf{v->v.isFinite()&&v in 0.0..1.0}?:error("Invalid selection geometry.")}
        return List(4){P(n[it*2],n[it*2+1])}.also{require(valid(it)){"Invalid selection geometry."}}
    }
    fun valid(q:List<P>):Boolean {
        if(q.size!=4||q.any{!it.x.isFinite()||!it.y.isFinite()||it.x !in 0.0..1.0||it.y !in 0.0..1.0})return false
        var area=0.0
        for(i in 0..3){val a=q[i];val b=q[(i+1)%4];val c=q[(i+2)%4]
            if(hypot(b.x-a.x,b.y-a.y)<.001||(b.x-a.x)*(c.y-b.y)-(b.y-a.y)*(c.x-b.x)<=1e-8)return false
            area+=a.x*b.y-b.x*a.y
        }
        return area>1e-6
    }
    // q is already validated by parse. Edges are inclusive.
    fun contains(q:List<P>,x:Double,y:Double):Boolean {
        if(!x.isFinite()||!y.isFinite())return false
        return (0..3).all{val a=q[it];val b=q[(it+1)%4];(b.x-a.x)*(y-a.y)-(b.y-a.y)*(x-a.x)>=-1e-8}
    }
    fun dimensions(q:List<P>,w:Int,h:Int):Pair<Double,Double>{
        fun edge(i:Int,j:Int)=hypot((q[i].x-q[j].x)*w,(q[i].y-q[j].y)*h)
        return (edge(0,1)+edge(2,3))/2 to (edge(1,2)+edge(3,0))/2
    }
}
