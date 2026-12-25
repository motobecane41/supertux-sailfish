from pathlib import Path
src=Path('game/src')
groups=[]
for glob in ['*/*.cpp','supertux/menu/*.cpp','video/sdl/*.cpp','video/null/*.cpp']:
    files=sorted(src.glob(glob))
    for i in range(0,len(files),10):
        group=Path('build')/('batch%d.cpp'%len(groups))
        data=''.join('#include "'+str(f)+'"\n' for f in files[i:i+10])
        if not group.exists() or group.read_text()!=data:group.write_text(data)
        groups.append(str(group))
