// MixPlus node-beam core. GPL-3.0; approach modelled on Rigs of Rods (node/beam).
#pragma once
#include <vector>
#include <cmath>
#include <algorithm>
struct V{float x=0,y=0,z=0;
 V operator+(V o)const{return{x+o.x,y+o.y,z+o.z};}
 V operator-(V o)const{return{x-o.x,y-o.y,z-o.z};}
 V operator*(float s)const{return{x*s,y*s,z*s};}
 float len()const{return std::sqrt(x*x+y*y+z*z);}
 float dot(V o)const{return x*o.x+y*o.y+z*o.z;}};
struct Node{V p,v,f;bool wheel,front;};
struct Beam{int a,b;float rest,orig;bool broken;};
struct Input{float throttle=0,brake=0,steer=0;};
struct Car{
 std::vector<Node> n,n0;std::vector<Beam> beams;
 float wallZ=1e9f;
 static constexpr float DT=1/2000.f,MASS=2800,K=2e6f,DAMP=3000,YIELD=.02f,BREAK=.25f;
 Car(){
  for(int z=0;z<5;z++)for(int y=0;y<3;y++)for(int x=0;x<3;x++)
   n.push_back({{(x-1)*.95f,.4f+y*.6f,(z-2)*1.2f},{},{},y==0&&x!=1&&(z==0||z==4),z==4});
  for(int i=0;i<(int)n.size();i++)for(int j=i+1;j<(int)n.size();j++){
   float d=(n[i].p-n[j].p).len(); if(d<2.0f)beams.push_back({i,j,d,d,false});}
  n0=n;
 }
 void repair(){n=n0;for(auto&b:beams){b.rest=b.orig;b.broken=false;}}
 void step(const Input&in){
  const float m=MASS/n.size();
  for(auto&a:n)a.f={0,-9.81f*m,0};
  for(auto&b:beams){ if(b.broken)continue;
   V d=n[b.b].p-n[b.a].p;float l=d.len();if(l<1e-4f)continue;
   V u=d*(1/l);float s=(l-b.rest)/b.orig;
   if(std::fabs(s)>BREAK){b.broken=true;continue;}
   if(std::fabs(s)>YIELD){b.rest+=(s-(s>0?YIELD:-YIELD))*b.orig;if(std::fabs(b.rest-b.orig)>.07f*b.orig){b.broken=true;continue;}}
   V f=u*(K*(l-b.rest)+DAMP*(n[b.b].v-n[b.a].v).dot(u));
   n[b.a].f=n[b.a].f+f;n[b.b].f=n[b.b].f-f;}
  V h=n[13+18].p-n[13-9].p; h.y=0; h=h*(1/std::max(h.len(),1e-4f)); // heading
  for(auto&a:n){
   float pen=(a.wheel?.42f:0)-a.p.y;
   if(pen>0){
    float N=std::max(0.f,pen*4e5f-a.v.y*4000);a.f.y+=N;
    V fw=h;
    if(a.wheel&&a.front){float c=std::cos(in.steer),s=std::sin(in.steer);
     fw={h.x*c+h.z*s,0,h.z*c-h.x*s};}
    V side={fw.z,0,-fw.x};
    float vf=a.v.dot(fw),vs=a.v.dot(side);
    float grip=(a.wheel?1.0f:.6f)*N;
    float fs=std::clamp(-vs*m/DT*.05f,-grip,grip);
    float roll=a.wheel?.02f+in.brake*.9f:.6f;
    float ff=std::clamp(-vf*m/DT*.05f,-roll*N,roll*N);
    if(a.wheel)ff+=in.throttle*3500*std::max(.15f,1-broken()/40.f);
    a.f=a.f+side*fs+fw*ff;
   }
   if(a.p.z>wallZ&&a.p.z<wallZ+1.5f&&std::fabs(a.p.x)<8)a.f.z+=std::min(0.f,-(a.p.z-wallZ)*4e5f-a.v.z*4e4f);
  }
  for(auto&a:n){a.v=a.v+a.f*(DT/m);a.p=a.p+a.v*DT;}
 }
 void run(float sec,const Input&in){for(int i=0;i<int(sec/DT);i++)step(in);}
 float speedKmh()const{V v;for(auto&a:n)v=v+a.v;return v.len()/n.size()*3.6f;}
 V center()const{V c;for(auto&a:n)c=c+a.p;return c*(1.f/n.size());}
 float dent()const{float s=0;for(auto&b:beams)s+=std::fabs(b.rest-b.orig);return s;}
 int broken()const{int c=0;for(auto&b:beams)c+=b.broken;return c;}
};
