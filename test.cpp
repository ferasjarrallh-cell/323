#include "SoftBody.h"
#include <cstdio>
#include <chrono>
void crash(float kmh){
 Car c;c.run(1,{});c.wallZ=c.center().z+6;
 for(auto&a:c.n)a.v.z=kmh/3.6f;
 c.run(2,{});
 printf("crash %3.0f km/h: dent=%.3f m broken=%d/%zu finite=%d\n",kmh,c.dent(),c.broken(),c.beams.size(),std::isfinite(c.center().z));
 c.repair();printf("  repair: dent=%.3f broken=%d\n",c.dent(),c.broken());
}
int main(){
 Car c;c.run(1,{});printf("rest: dent=%.3f broken=%d speed=%.1f\n",c.dent(),c.broken(),c.speedKmh());
 c.run(5,{1,0,0});printf("throttle 5s: %.0f km/h, z=%.1f, dent=%.3f\n",c.speedKmh(),c.center().z,c.dent());
 c.run(3,{0,1,0});printf("brake 3s: %.1f km/h\n",c.speedKmh());
 c.run(3,{1,0,.3f});printf("steer: x=%.1f\n",c.center().x);
 for(float v:{10,50,120})crash(v);
 Car p;auto t=std::chrono::steady_clock::now();p.run(10,{1,0,0});
 printf("10 s sim took %.2f s (this PC, not iPhone)\n",std::chrono::duration<double>(std::chrono::steady_clock::now()-t).count());
}
