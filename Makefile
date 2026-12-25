ROOT:=$(CURDIR)
CROSS:=$(ROOT)/cross
SYS:=$(ROOT)/sysroot
export LD_LIBRARY_PATH:=$(CROSS)/usr/lib/x86_64-linux-gnu
export PATH:=$(CROSS)/usr/bin:$(CROSS)/usr/aarch64-linux-gnu/bin:$(PATH)
CC=$(CROSS)/usr/bin/aarch64-linux-gnu-gcc-12
CXX=$(CROSS)/usr/bin/aarch64-linux-gnu-g++-12
ARCH=--sysroot=$(CROSS) -B$(CROSS)/usr/aarch64-linux-gnu/bin/
EXT=game/external
INC=$(SYS)/usr/include
CPPFLAGS=$(ARCH) -Ibuild -I. -Igame/src $(addprefix -I$(EXT)/,SDL_ttf squirrel/include tinygettext/include sexp-cpp/include findlocale obstack SDL_SavePNG partio_zip) -isystem $(INC)/aarch64-linux-gnu -isystem $(INC)/SDL2 -isystem $(INC)/freetype2 -isystem $(INC)/AL -isystem $(INC) -DGLM_ENABLE_EXPERIMENTAL -DSEXP_USE_LOCALE -DNDEBUG -MMD -MP
CXXFLAGS=-include memory -include limits -include cstdint -std=gnu++14 -O1 -fno-strict-aliasing
CFLAGS=-O2 -fno-strict-aliasing
FILES=$(wildcard build/batch*.cpp $(EXT)/squirrel/squirrel/*.cpp $(EXT)/squirrel/sqstdlib/*.cpp $(EXT)/tinygettext/src/*.cpp $(EXT)/sexp-cpp/src/*.cpp) $(EXT)/partio_zip/zip_manager.cpp game/src/main.cpp
CFILES=$(wildcard $(EXT)/obstack/*.c) $(EXT)/findlocale/findlocale.c $(EXT)/SDL_SavePNG/savepng.c $(EXT)/SDL_ttf/SDL_ttf.c
OBJ=$(FILES:.cpp=.o) $(CFILES:.c=.o)
LIBDIR=$(SYS)/usr/lib/aarch64-linux-gnu
LIBS=-Wl,--as-needed -Llink-sailfish -L$(LIBDIR) -L$(SYS)/lib/aarch64-linux-gnu -lSDL2_image -lSDL2 -lphysfs -lopenal -lvorbisfile -lvorbis -logg -lfreetype -lpng16 -l:libz.so.1 -lcurl $(addprefix -l:libboost_,$(addsuffix .so.1.74.0,filesystem locale system date_time thread)) -pthread -ldl
supertux2: $(OBJ) link-sailfish/libcurl.so Makefile
	$(CXX) $(ARCH) -o $@ $(OBJ) $(LIBS) -Wl,--allow-shlib-undefined,--disable-new-dtags,-rpath,/usr/share/supertux2/lib
-include $(OBJ:.o=.d)
