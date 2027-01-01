package com.google.mlkit.vision.text
class Box(val left:Int,val top:Int,val right:Int,val bottom:Int){fun width()=right-left;fun height()=bottom-top}
class Text(val text:String,val textBlocks:List<Block> = emptyList()){
    class Block(val lines:List<Line>)
    class Line(val elements:List<Element>)
    class Element(val text:String,val boundingBox:Box?,val confidence:Float)
}
