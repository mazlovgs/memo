#pragma once
#include <cstdint>
#include <vector>
namespace tospik {
int count(const char* path);
struct Frame { int w=0,h=0; std::vector<uint32_t> argb; };
Frame decode(const char* path,int page,int maxSide);
void writePage(const char* path,bool append,int w,int h,const uint32_t* pixels,float dpiX,float dpiY);
}
