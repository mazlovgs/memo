#include "tiff_core.h"
#include <tiffio.h>
#include <algorithm>
#include <cmath>
#include <memory>
#include <stdexcept>
namespace tospik {
using Handle=std::unique_ptr<TIFF,decltype(&TIFFClose)>;
static Handle open(const char* path){
    auto opts=TIFFOpenOptionsAlloc();
    if(!opts)throw std::runtime_error("TIFF memory");
    TIFFOpenOptionsSetMaxSingleMemAlloc(opts,64*1024*1024);
    TIFFOpenOptionsSetMaxCumulatedMemAlloc(opts,96*1024*1024);
    TIFF* t=TIFFOpenExt(path,"r",opts);
    TIFFOpenOptionsFree(opts);
    if(!t)throw std::runtime_error("Invalid TIFF");
    return Handle(t,TIFFClose);
}
int count(const char* path){
    auto t=open(path);int n=1;
    while(!TIFFLastDirectory(t.get())){
        if(n>=300||!TIFFReadDirectory(t.get()))throw std::runtime_error("Invalid or excessive TIFF directories");
        ++n;
    }
    return n;
}
Frame decode(const char* path,int page,int maxSide){
    if(page<0||page>=300||maxSide<1||maxSide>3600)throw std::runtime_error("Invalid TIFF page");
    auto t=open(path);
    if(!TIFFSetDirectory(t.get(),static_cast<tdir_t>(page)))throw std::runtime_error("Missing TIFF page");
    uint32_t w=0,h=0;uint16_t orientation=ORIENTATION_TOPLEFT;
    if(!TIFFGetField(t.get(),TIFFTAG_IMAGEWIDTH,&w)||!TIFFGetField(t.get(),TIFFTAG_IMAGELENGTH,&h)||
       w==0||h==0||uint64_t(w)*h>16000000||w>30000||h>30000)throw std::runtime_error("TIFF page exceeds safe decode size");
    TIFFGetFieldDefaulted(t.get(),TIFFTAG_ORIENTATION,&orientation);
    if(orientation<1||orientation>8)throw std::runtime_error("Invalid orientation");
    // Decode raw raster and apply all eight TIFF orientations explicitly.
    if(!TIFFSetField(t.get(),TIFFTAG_ORIENTATION,ORIENTATION_TOPLEFT))throw std::runtime_error("TIFF orientation");
    std::vector<uint32_t> raster(size_t(w)*h);
    if(!TIFFReadRGBAImageOriented(t.get(),w,h,raster.data(),ORIENTATION_TOPLEFT,1))throw std::runtime_error("TIFF decoder rejected page");
    int ow=orientation>=5?h:w,oh=orientation>=5?w:h;
    double factor=std::min(1.0,double(maxSide)/std::max(ow,oh));
    Frame f;f.w=std::max(1,int(std::round(ow*factor)));f.h=std::max(1,int(std::round(oh*factor)));
    f.argb.resize(size_t(f.w)*f.h);
    for(int y=0;y<f.h;y++)for(int x=0;x<f.w;x++){
        int a=std::min(ow-1,int((x+.5)*ow/f.w)),b=std::min(oh-1,int((y+.5)*oh/f.h));
        int sx=a,sy=b;
        switch(orientation){
            case 2:sx=w-1-a;break;
            case 3:sx=w-1-a;sy=h-1-b;break;
            case 4:sy=h-1-b;break;
            case 5:sx=b;sy=a;break;
            case 6:sx=b;sy=h-1-a;break;
            case 7:sx=w-1-b;sy=h-1-a;break;
            case 8:sx=w-1-b;sy=a;break;
        }
        uint32_t p=raster[size_t(sy)*w+sx];unsigned alpha=TIFFGetA(p);
        // libtiff RGBA raster uses associated alpha; composite over white.
        unsigned r=std::min(255u,unsigned(TIFFGetR(p))+255-alpha);
        unsigned g=std::min(255u,unsigned(TIFFGetG(p))+255-alpha);
        unsigned blue=std::min(255u,unsigned(TIFFGetB(p))+255-alpha);
        f.argb[size_t(y)*f.w+x]=0xff000000u|(r<<16)|(g<<8)|blue;
    }
    return f;
}
void writePage(const char* path,bool append,int w,int h,const uint32_t* pixels,float dpiX,float dpiY){
    if(w<1||h<1||int64_t(w)*h>16000000||!pixels||!std::isfinite(dpiX)||!std::isfinite(dpiY))
        throw std::runtime_error("Invalid TIFF output");
    Handle t(TIFFOpen(path,append?"a":"w"),TIFFClose);
    if(!t)throw std::runtime_error("TIFF output unavailable");
    if(!TIFFSetField(t.get(),TIFFTAG_IMAGEWIDTH,w)||!TIFFSetField(t.get(),TIFFTAG_IMAGELENGTH,h)||
       !TIFFSetField(t.get(),TIFFTAG_SAMPLESPERPIXEL,3)||!TIFFSetField(t.get(),TIFFTAG_BITSPERSAMPLE,8)||
       !TIFFSetField(t.get(),TIFFTAG_PLANARCONFIG,PLANARCONFIG_CONTIG)||!TIFFSetField(t.get(),TIFFTAG_PHOTOMETRIC,PHOTOMETRIC_RGB)||
       !TIFFSetField(t.get(),TIFFTAG_ORIENTATION,ORIENTATION_TOPLEFT)||!TIFFSetField(t.get(),TIFFTAG_COMPRESSION,COMPRESSION_ADOBE_DEFLATE)||
       !TIFFSetField(t.get(),TIFFTAG_PREDICTOR,PREDICTOR_HORIZONTAL)||!TIFFSetField(t.get(),TIFFTAG_ROWSPERSTRIP,TIFFDefaultStripSize(t.get(),0))||
       !TIFFSetField(t.get(),TIFFTAG_RESOLUTIONUNIT,RESUNIT_INCH)||
       !TIFFSetField(t.get(),TIFFTAG_XRESOLUTION,std::clamp(dpiX,1.f,2400.f))||
       !TIFFSetField(t.get(),TIFFTAG_YRESOLUTION,std::clamp(dpiY,1.f,2400.f)))
        throw std::runtime_error("TIFF output metadata");
    std::vector<uint8_t> row(size_t(w)*3);
    for(int y=0;y<h;y++){
        for(int x=0;x<w;x++){
            uint32_t p=pixels[size_t(y)*w+x];row[3*x]=uint8_t(p>>16);row[3*x+1]=uint8_t(p>>8);row[3*x+2]=uint8_t(p);
        }
        if(TIFFWriteScanline(t.get(),row.data(),y,0)<0)throw std::runtime_error("TIFF scanline write failed");
    }
    if(!TIFFWriteDirectory(t.get())||!TIFFFlush(t.get()))throw std::runtime_error("TIFF page commit failed");
}

}
