#pragma once
#include <SDL.h>
#include <algorithm>
#include <cmath>

namespace sailfish {
// Render in landscape at a stable game scale, also when the compositor
// supplies a portrait window. Input uses the inverse of this rotation.
struct Layout {
  bool portrait = true;
  int width = 1056, height = 480;
  void resize(int w, int h) {
    if (w<=0 || h<=0) return;
    portrait = h>w;
    width = std::min(1368, std::max(640, int(std::round(480.0*std::max(w,h)/std::min(w,h)))));
  }
  void transform(float& x,float& y,bool relative=false) const {
    if (portrait) {
      float u=x;
      x=y;
      y=(relative?0.f:1.f)-u;
    }
  }
};
inline Layout& layout() { static Layout l; return l; }
}
