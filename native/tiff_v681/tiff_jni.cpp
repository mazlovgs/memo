#include "tiff_core.h"
#include <jni.h>
#include <string>
#include <stdexcept>
static std::string path(JNIEnv* env,jbyteArray bytes){
    if(!bytes)throw std::runtime_error("Missing TIFF path");
    jsize n=env->GetArrayLength(bytes);
    if(n<1||n>16384)throw std::runtime_error("Invalid TIFF path");
    std::string p(n,'\0');env->GetByteArrayRegion(bytes,0,n,reinterpret_cast<jbyte*>(&p[0]));
    if(env->ExceptionCheck()||p.find('\0')!=std::string::npos)throw std::runtime_error("Invalid TIFF path");
    return p;
}
static void fail(JNIEnv* env){
    if(!env->ExceptionCheck()){auto e=env->FindClass("java/io/IOException");if(e)env->ThrowNew(e,"TIFF sayfası güvenli biçimde işlenemedi.");}
}
static jint count(JNIEnv* env,jobject,jbyteArray bytes){
    try{return tospik::count(path(env,bytes).c_str());}catch(...){fail(env);return 0;}
}
static jintArray decode(JNIEnv* env,jobject,jbyteArray bytes,jint page,jint side){
    try{
        auto f=tospik::decode(path(env,bytes).c_str(),page,side);
        jintArray out=env->NewIntArray(static_cast<jsize>(f.argb.size()+2));if(!out)return nullptr;
        jint dims[]={f.w,f.h};env->SetIntArrayRegion(out,0,2,dims);
        env->SetIntArrayRegion(out,2,static_cast<jsize>(f.argb.size()),reinterpret_cast<const jint*>(f.argb.data()));
        return env->ExceptionCheck()?nullptr:out;
    }catch(...){fail(env);return nullptr;}
}

static void write(JNIEnv* env,jobject,jbyteArray bytes,jboolean append,jint w,jint h,jintArray data,jfloat dx,jfloat dy){
    jint* values=nullptr;
    try{
        if(!data||w<=0||h<=0||int64_t(w)*h!=env->GetArrayLength(data)||int64_t(w)*h>16000000)throw std::runtime_error("Invalid pixel array");
        values=env->GetIntArrayElements(data,nullptr);if(!values)throw std::runtime_error("Pixel access");
        tospik::writePage(path(env,bytes).c_str(),append==JNI_TRUE,w,h,reinterpret_cast<const uint32_t*>(values),dx,dy);
        env->ReleaseIntArrayElements(data,values,JNI_ABORT);
    }catch(...){if(values)env->ReleaseIntArrayElements(data,values,JNI_ABORT);fail(env);}
}
extern "C" JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM* vm,void*){
    JNIEnv* env=nullptr;if(vm->GetEnv(reinterpret_cast<void**>(&env),JNI_VERSION_1_6)!=JNI_OK)return JNI_ERR;
    jclass klass=env->FindClass(TOSPIK_TIFF_CLASS);if(!klass)return JNI_ERR;
    JNINativeMethod methods[]={
        {const_cast<char*>("nativeCount"),const_cast<char*>("([B)I"),reinterpret_cast<void*>(count)},
        {const_cast<char*>("nativeDecode"),const_cast<char*>("([BII)[I"),reinterpret_cast<void*>(decode)},
        {const_cast<char*>("nativeWrite"),const_cast<char*>("([BZII[IFF)V"),reinterpret_cast<void*>(write)}
    };
    return env->RegisterNatives(klass,methods,3)==0?JNI_VERSION_1_6:JNI_ERR;
}
