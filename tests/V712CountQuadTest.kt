import kotlin.math.abs

fun main(){
    val q=CountQuadV712.parse(listOf(.15,.10,.80,.20,.72,.90,.05,.80),emptyList())
    check(CountQuadV712.valid(q))
    check(CountQuadV712.contains(q,.4,.5))
    check(!CountQuadV712.contains(q,.06,.12))
    check(!CountQuadV712.contains(q,.79,.87))
    check(q.all{CountQuadV712.contains(q,it.x,it.y)})
    check(!CountQuadV712.contains(q,Double.NaN,.5))
    val sample=CountQuadV712.parse(listOf(.40,.40,.45,.42,.44,.47,.39,.45),emptyList())
    check(sample.all{CountQuadV712.contains(q,it.x,it.y)})
    val (w,h)=CountQuadV712.dimensions(sample,720,540)
    check(abs(w-kotlin.math.hypot(.05*720,.02*540))<1e-8)
    check(abs(h-kotlin.math.hypot(.01*720,.05*540))<1e-8)
    val tiny=CountQuadV712.rectangle(listOf(.4,.4,.42,.42))
    check(CountQuadV712.valid(tiny))
    check(!CountQuadV712.valid(listOf(q[0],q[2],q[1],q[3])))
    check(runCatching{CountQuadV712.parse(listOf(0.0,0.0),q)}.isFailure)
    check(runCatching{CountQuadV712.parse(listOf(.1,.1,.2,.1,.2,.2,Double.NaN,.2),q)}.isFailure)
    val all=CountQuadV712.parse(emptyList<Any>(),CountQuadV712.rectangle(listOf(0.0,0.0,1.0,1.0)))
    check(CountQuadV712.contains(all,1.0,1.0))
    println("V712 convex ROI, inclusive boundaries, small/rotated sample dimensions and invalid input PASS")
}
