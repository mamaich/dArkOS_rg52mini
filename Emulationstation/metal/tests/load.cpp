#include "../MetalLoad.h"
#include "../MetalMemory.h"
#include <cassert>
#include <sstream>
#include <unistd.h>
int main(){
 char file[]="tmp/governor-XXXXXX";
 int fd=mkstemp(file);assert(fd>=0);close(fd);
 MetalLoad::Policy p(file);
 assert(!p.apply(true)&&!p.enabled);
 assert(p.write("performance")&&p.apply(true)&&p.read()=="schedutil");
 assert(p.apply(true)&&p.apply(false)&&p.read()=="performance");
 assert(p.apply(true)&&p.write("ondemand")&&p.apply(true));
 assert(p.apply(false)&&p.read()=="ondemand");
 assert(p.apply(true)&&p.write("interactive")&&p.apply(false)&&p.read()=="interactive");
 assert(p.write("schedutil")&&p.apply(true)&&p.apply(false)&&p.read()=="schedutil");
 unlink(file);
 const std::string prefix="sudo perfmax %GOVERNOR% %ROM%;";
 const std::string tail=" nice -n -19 env TEST=1 /usr/local/bin/%EMULATOR% %ROM%; sudo perfnorm";
 auto cmd=prefix+tail;
 MetalLoad::prepare(cmd,false);assert(cmd==prefix+tail);
 MetalLoad::prepare(cmd,true);
 assert(cmd.find(prefix+" echo schedutil > ")==0&&cmd.substr(cmd.size()-tail.size())==tail);
 std::string love="love.sh %ROM%";MetalLoad::prepare(love,true);assert(love=="love.sh %ROM%");
 auto parse=[](const char* s){std::istringstream input(s);return MetalMemory::used(input);};
 assert(parse("MemTotal: 2015532 kB\nMemFree: 954624 kB\nMemAvailable: 1415936 kB\n")==599596);
 assert(parse("MemAvailable: 20 kB\nMemTotal: 20 kB\n")==0);
 assert(parse("MemTotal: 20 kB\nMemAvailable: 21 kB\n")==-1);
 assert(parse("MemTotal: 20 kB\nMemFree: 3 kB\n")==-1);
 assert(parse("MemTotal: bad\n")==-1);
 puts("PASS CPU enable/restore/reapply, dArkOS command and RAM");
}
