#include "tiff_core.h"
#include <tiffio.h>
#include <cassert>
#include <cstdio>
#include <stdexcept>
#include <vector>
static void page(TIFF* t,int orientation,int compression,int red){
    assert(TIFFSetField(t,TIFFTAG_IMAGEWIDTH,4));
    assert(TIFFSetField(t,TIFFTAG_IMAGELENGTH,3));
    assert(TIFFSetField(t,TIFFTAG_SAMPLESPERPIXEL,3));
    assert(TIFFSetField(t,TIFFTAG_BITSPERSAMPLE,8));
    assert(TIFFSetField(t,TIFFTAG_PLANARCONFIG,PLANARCONFIG_CONTIG));
    assert(TIFFSetField(t,TIFFTAG_PHOTOMETRIC,PHOTOMETRIC_RGB));
    assert(TIFFSetField(t,TIFFTAG_ORIENTATION,orientation));
    assert(TIFFSetField(t,TIFFTAG_COMPRESSION,compression));
    assert(TIFFSetField(t,TIFFTAG_ROWSPERSTRIP,compression==COMPRESSION_JPEG?16:3));
    for(int y=0;y<3;y++){
        unsigned char row[12];for(int x=0;x<4;x++){row[3*x]=red;row[3*x+1]=20*y;row[3*x+2]=10*x;}
        assert(TIFFWriteScanline(t,row,y,0)>=0);
    }
    assert(TIFFWriteDirectory(t));
}
static void fax(TIFF* t){
    assert(TIFFSetField(t,TIFFTAG_IMAGEWIDTH,16));
    assert(TIFFSetField(t,TIFFTAG_IMAGELENGTH,2));
    assert(TIFFSetField(t,TIFFTAG_SAMPLESPERPIXEL,1));
    assert(TIFFSetField(t,TIFFTAG_BITSPERSAMPLE,1));
    assert(TIFFSetField(t,TIFFTAG_PLANARCONFIG,PLANARCONFIG_CONTIG));
    assert(TIFFSetField(t,TIFFTAG_PHOTOMETRIC,PHOTOMETRIC_MINISWHITE));
    assert(TIFFSetField(t,TIFFTAG_COMPRESSION,COMPRESSION_CCITTFAX4));
    assert(TIFFSetField(t,TIFFTAG_ROWSPERSTRIP,2));
    unsigned char rows[2][2]={{0,255},{255,0}};
    for(int y=0;y<2;y++)assert(TIFFWriteScanline(t,rows[y],y,0)>=0);
    assert(TIFFWriteDirectory(t));
}
int main(int argc,char** argv){
    assert(argc==2);auto t=TIFFOpen(argv[1],"w");assert(t);
    page(t,1,COMPRESSION_LZW,220);page(t,6,COMPRESSION_ADOBE_DEFLATE,100);page(t,1,COMPRESSION_NONE,40);page(t,1,COMPRESSION_JPEG,150);fax(t);TIFFClose(t);
    assert(tospik::count(argv[1])==5);
    auto a=tospik::decode(argv[1],0,100);assert(a.w==4&&a.h==3&&a.argb[0]==0xffdc0000);
    auto b=tospik::decode(argv[1],1,100);assert(b.w==3&&b.h==4&&b.argb[0]==0xff642800);
    auto c=tospik::decode(argv[1],2,2);assert(c.w==2&&c.h==2);
    auto j=tospik::decode(argv[1],3,100);assert(j.w==4&&j.h==3&&((j.argb[0]>>16)&255)>100);
    auto f=tospik::decode(argv[1],4,100);assert(f.w==16&&f.h==2&&f.argb[0]==0xffffffff&&f.argb[15]==0xff000000);
    bool rejected=false;try{tospik::decode(argv[1],5,100);}catch(...){rejected=true;}assert(rejected);
    std::remove(argv[1]);
    std::vector<uint32_t> red(24,0xffdb1020),green(30,0xff30dc20);
    tospik::writePage(argv[1],false,6,4,red.data(),150,150);
    tospik::writePage(argv[1],true,5,6,green.data(),300,300);
    assert(tospik::count(argv[1])==2);
    auto rr=tospik::decode(argv[1],0,100);auto gg=tospik::decode(argv[1],1,100);
    assert(rr.w==6&&rr.h==4&&rr.argb==red&&gg.w==5&&gg.h==6&&gg.argb==green);
    std::remove(argv[1]);puts("V681 libtiff multipage/orientation and lossless encoder regression PASS");
}
