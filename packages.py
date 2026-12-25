"""Extract a private cross-toolchain and target libraries, without running package scripts."""
import lzma,sys,subprocess,hashlib,concurrent.futures
from pathlib import Path
def run(arch,packages):
    root=Path('cross' if arch=='amd64' else 'sysroot')
    root.mkdir(exist_ok=True)
    records={}
    with lzma.open('/tmp/st-'+arch+'.xz','rt') as f:
        for line in f:
            if line.startswith('Package: '):
                name=line.split()[1]
                record=records.setdefault(name,{}) if name in packages else None
            if record is not None and ': ' in line:
                k,v=line.strip().split(': ',1) if ': ' in line.strip() else ('','')
                if k in ('Filename','SHA256'):record[k]=v
    print('Unknown',packages-records.keys(),flush=True)
    def get(name):
        rec=records[name]
        deb=Path('/tmp')/Path(rec['Filename']).name
        if not deb.exists() or hashlib.sha256(deb.read_bytes()).hexdigest()!=rec['SHA256']:
            subprocess.run(['curl','-fsSL','--retry','2','https://deb.debian.org/debian/'+rec['Filename'],'-o',str(deb)],check=True)
        if hashlib.sha256(deb.read_bytes()).hexdigest()!=rec['SHA256']:raise ValueError(name)
        return deb
    with concurrent.futures.ThreadPoolExecutor(5) as pool:
        for f in pool.map(get,sorted(records)):
            subprocess.run(['dpkg-deb','-x',str(f),str(root)],check=True)
            print(f.name,flush=True)
if __name__=='__main__':
    if len(sys.argv)>1:run(sys.argv[1],set(sys.argv[2:]))
    else:
        run('amd64',set('g++-12-aarch64-linux-gnu gcc-12-aarch64-linux-gnu cpp-12-aarch64-linux-gnu binutils-aarch64-linux-gnu libstdc++-12-dev-arm64-cross libgcc-12-dev-arm64-cross libc6-dev-arm64-cross libc6-arm64-cross libgcc-s1-arm64-cross libstdc++6-arm64-cross linux-libc-dev-arm64-cross libisl23 libmpc3'.split()))
        run('arm64',set('libboost1.74-dev libglm-dev libpng-dev libfreetype-dev libsdl2-image-dev libopenal-dev libogg-dev libvorbis-dev libphysfs-dev zlib1g-dev libsdl2-image-2.0-0 libopenal1 libogg0 libvorbis0a libvorbisfile3 libphysfs1 libboost-filesystem1.74.0 libboost-system1.74.0 libboost-locale1.74.0 libboost-date-time1.74.0 libboost-thread1.74.0 libboost-chrono1.74.0 libboost-atomic1.74.0 libicu72 libpng16-16 libfreetype6 libfribidi-dev libharfbuzz-dev libraqm-dev libraqm0 libfribidi0 libharfbuzz0b libgraphite2-3 libjpeg62-turbo libtiff6 libwebp7 libjbig0 liblerc4 libdeflate0 libsndio7.0 libasound2 libbsd0 libmd0 libbrotli1'.split()))
