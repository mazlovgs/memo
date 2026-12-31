package com.google.mlkit.vision.text
import com.google.android.gms.tasks.Task
import com.google.mlkit.vision.common.InputImage
class Text(val text:String)
fun interface TextRecognizer {fun process(input:InputImage):Task<Text>}
