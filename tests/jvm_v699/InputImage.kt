package com.google.mlkit.vision.common
import android.graphics.Bitmap
class InputImage(val bitmap:Bitmap){companion object{@Suppress("UNUSED_PARAMETER") fun fromBitmap(bitmap:Bitmap,rotation:Int)=InputImage(bitmap)}}
