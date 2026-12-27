// GPL-3.0
#import <UIKit/UIKit.h>
#import <SceneKit/SceneKit.h>
#include <vector>
#include "SoftBody.h"
struct Part{std::vector<V> rest;SCNNode*node;SCNMaterial*mat;};
static SCNMaterial*Mat(UIColor*c,float metal,float rough){SCNMaterial*m=[SCNMaterial material];
 m.lightingModelName=SCNLightingModelPhysicallyBased;m.diffuse.contents=c;m.metalness.contents=@(metal);m.roughness.contents=@(rough);m.doubleSided=YES;return m;}
static UIColor*RGB(float r,float g,float b){return [UIColor colorWithRed:r green:g blue:b alpha:1];}
static Part Box(float x,float y0,float y1,float z0,float z1,float taper,SCNMaterial*mat){
 Part p;p.mat=mat;p.node=[SCNNode node];float lo[3]={-x,y0,z0},hi[3]={x,y1,z1};const int S=6;
 for(int a=0;a<3;a++)for(int side=0;side<2;side++)for(int i=0;i<S;i++)for(int j=0;j<S;j++){
  int order[6][2]={{0,0},{1,0},{1,1},{0,0},{1,1},{0,1}};
  for(int k=0;k<6;k++){int q=side?k:5-k;float c[3];int u=(a+1)%3,w=(a+2)%3;
   c[a]=side?hi[a]:lo[a];
   c[u]=lo[u]+(hi[u]-lo[u])*(i+order[q][0])/S;c[w]=lo[w]+(hi[w]-lo[w])*(j+order[q][1])/S;
   float t=(c[1]-y0)/(y1-y0),mid=(z0+z1)/2;
   p.rest.push_back({c[0]*(1-taper*t*.5f),c[1],mid+(c[2]-mid)*(1-taper*t)});}}
 return p;}
// soft-body skin: each vertex follows the 8 lattice nodes around it
static V Skin(const Car&car,V r){
 float g[3]={(r.x+.95f)/.95f,(r.y-.4f)/.6f,(r.z+2.4f)/1.2f};int m[3]={1,1,3},c[3];float f[3];
 for(int i=0;i<3;i++){c[i]=std::clamp((int)std::floor(g[i]),0,m[i]);f[i]=g[i]-c[i];}
 V o;for(int k=0;k<8;k++){int dx=k&1,dy=(k>>1)&1,dz=(k>>2)&1;
  float w=(dx?f[0]:1-f[0])*(dy?f[1]:1-f[1])*(dz?f[2]:1-f[2]);
  o=o+car.n[(c[2]+dz)*9+(c[1]+dy)*3+c[0]+dx].p*w;}
 return o;}
static SCNVector3 S3(V v){return SCNVector3Make(v.x,v.y,v.z);}

@interface Game:UIViewController<SCNSceneRendererDelegate>@end
@implementation Game{
 Car car;Input in;std::vector<Part> parts;SCNNode*cam,*sun,*wheel[4];UILabel*speed;
 bool gas,brake,left,right,reverse,inside,fix,hand;NSTimeInterval last;double acc;}
- (BOOL)prefersStatusBarHidden{return YES;}
- (UIInterfaceOrientationMask)supportedInterfaceOrientations{return UIInterfaceOrientationMaskLandscape;}
- (SCNNode*)add:(SCNGeometry*)g mat:(SCNMaterial*)m x:(float)x y:(float)y z:(float)z to:(SCNNode*)p{
 g.materials=@[m];SCNNode*n=[SCNNode nodeWithGeometry:g];n.position=SCNVector3Make(x,y,z);[p addChildNode:n];return n;}
- (UIButton*)button:(NSString*)t x:(CGFloat)x y:(CGFloat)y hold:(bool*)flag{
 UIButton*b=[UIButton buttonWithType:UIButtonTypeSystem];[b setTitle:t forState:UIControlStateNormal];
 b.tintColor=UIColor.whiteColor;b.backgroundColor=[RGB(.05,.2,.45) colorWithAlphaComponent:.7];b.layer.cornerRadius=14;
 b.titleLabel.font=[UIFont boldSystemFontOfSize:17];
 CGSize s=self.view.bounds.size;b.frame=CGRectMake(x<0?s.width+x:x,y<0?s.height+y:y,76,64);
 b.autoresizingMask=(x<0?UIViewAutoresizingFlexibleLeftMargin:UIViewAutoresizingFlexibleRightMargin)|(y<0?UIViewAutoresizingFlexibleTopMargin:UIViewAutoresizingFlexibleBottomMargin);
 [b addAction:[UIAction actionWithHandler:^(UIAction*a){*flag=(flag==&inside||flag==&reverse)?!*flag:true;}] forControlEvents:UIControlEventTouchDown];
 if(flag==&hand||flag==&gas||flag==&brake||flag==&left||flag==&right)
  [b addAction:[UIAction actionWithHandler:^(UIAction*a){*flag=false;}] forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside|UIControlEventTouchCancel];
 [self.view addSubview:b];return b;}
- (void)viewDidLoad{[super viewDidLoad];
 SCNView*v=[[SCNView alloc]initWithFrame:self.view.bounds];v.autoresizingMask=(UIViewAutoresizing)18;[self.view addSubview:v];
 SCNScene*s=[SCNScene scene];v.scene=s;SCNNode*root=s.rootNode;
 UIColor*sky=RGB(.62,.75,.9);s.background.contents=sky;s.lightingEnvironment.contents=sky;
 s.fogColor=RGB(.85,.72,.6);s.fogStartDistance=150;s.fogEndDistance=900;
 SCNFloor*fl=[SCNFloor floor];fl.reflectivity=0;[self add:fl mat:Mat(RGB(.82,.48,.22),0,1) x:0 y:-.02 z:0 to:root];
 [self add:[SCNBox boxWithWidth:15 height:.02 length:4000 chamferRadius:0] mat:Mat(RGB(.09,.09,.1),0,.85) x:0 y:-.01 z:1900 to:root];
 SCNMaterial*white=Mat(RGB(.9,.9,.9),0,.6),*yellow=Mat(RGB(.95,.7,.1),0,.6);
 for(float x:{-7.f,7.f})[self add:[SCNBox boxWithWidth:.18 height:.01 length:4000 chamferRadius:0] mat:white x:x y:.005 z:1900 to:root];
 for(float x:{-.2f,.2f})[self add:[SCNBox boxWithWidth:.14 height:.01 length:4000 chamferRadius:0] mat:yellow x:x y:.005 z:1900 to:root];
 SCNNode*dash=[SCNNode node];
 for(int z=0;z<200;z++)for(float x:{-3.6f,3.6f})[self add:[SCNBox boxWithWidth:.15 height:.01 length:4 chamferRadius:0] mat:white x:x y:.006 z:z*12 to:dash];
 [root addChildNode:[dash flattenedClone]];
 SCNMaterial*rock=Mat(RGB(.55,.3,.18),0,1);
 for(int i=0;i<60;i++){float h=30+(i*37)%70;SCNCone*c=[SCNCone coneWithTopRadius:h*.15 bottomRadius:h*1.6 height:h];c.radialSegmentCount=9;
  [self add:c mat:rock x:(i%2?1:-1)*(220+(i*53)%160) y:h/2-1 z:(i/2)*120-300 to:root];}
 car.wallZ=250;[self add:[SCNBox boxWithWidth:16 height:2 length:1 chamferRadius:.05] mat:Mat(RGB(.55,.55,.55),0,.9) x:0 y:1 z:250.5 to:root];
 SCNMaterial*paint=Mat(RGB(.92,.9,.83),.35,.25);paint.clearCoat.contents=@1.0;
 SCNMaterial*glass=Mat(RGB(.04,.07,.1),.9,.05),*trim=Mat(RGB(.03,.03,.03),0,.6);
 parts={Box(1.02,.55,1.15,-2.45,2.45,.02,paint),Box(.98,1.15,1.72,-2.3,.8,.18,glass),Box(.86,1.72,1.8,-1.9,.35,.05,paint),
  Box(1.06,.38,.62,2.3,2.6,0,trim),Box(1.06,.38,.62,-2.6,-2.3,0,trim),Box(.6,.78,1.05,2.44,2.48,0,trim),
  Box(.9,.95,1.08,2.43,2.47,0,Mat(RGB(1,.97,.85),0,.1)),Box(.95,.95,1.1,-2.48,-2.43,0,Mat(RGB(.7,.02,.02),0,.2))};
 parts[6].mat.emission.contents=RGB(.5,.48,.4);
 for(auto&p:parts)[root addChildNode:p.node];
 for(int i=0;i<4;i++){wheel[i]=[SCNNode node];[root addChildNode:wheel[i]];
  SCNNode*t=[self add:[SCNTube tubeWithInnerRadius:.27 outerRadius:.44 height:.34] mat:trim x:0 y:0 z:0 to:wheel[i]];t.eulerAngles=SCNVector3Make(0,0,M_PI_2);
  SCNNode*r=[self add:[SCNCylinder cylinderWithRadius:.27 height:.3] mat:Mat(RGB(.75,.76,.78),1,.25) x:0 y:0 z:0 to:wheel[i]];r.eulerAngles=SCNVector3Make(0,0,M_PI_2);}
 cam=[SCNNode node];cam.camera=[SCNCamera camera];cam.camera.zFar=1500;cam.camera.fieldOfView=65;cam.camera.wantsHDR=YES;[root addChildNode:cam];
 sun=[SCNNode node];sun.light=[SCNLight light];sun.light.type=SCNLightTypeDirectional;sun.light.intensity=1400;sun.light.color=RGB(1,.93,.8);
 sun.light.castsShadow=YES;sun.light.shadowMapSize=CGSizeMake(1024,1024);sun.light.shadowSampleCount=4;sun.eulerAngles=SCNVector3Make(-.8,.6,0);[root addChildNode:sun];
 speed=[[UILabel alloc]initWithFrame:CGRectMake(self.view.bounds.size.width/2-90,12,180,36)];speed.autoresizingMask=(UIViewAutoresizing)5;
 speed.textColor=UIColor.whiteColor;speed.font=[UIFont monospacedDigitSystemFontOfSize:24 weight:UIFontWeightBold];speed.textAlignment=NSTextAlignmentCenter;[self.view addSubview:speed];
 [self button:@"◀︎" x:60 y:-90 hold:&left];[self button:@"▶︎" x:150 y:-90 hold:&right];
 [self button:@"بنزين" x:-140 y:-90 hold:&gas];[self button:@"فرامل" x:-230 y:-90 hold:&brake];
 [self button:@"إصلاح" x:60 y:16 hold:&fix];[self button:@"كاميرا" x:-140 y:16 hold:&inside];[self button:@"D/R" x:-230 y:16 hold:&reverse];
 [self button:@"جلنط" x:-320 y:-90 hold:&hand];
 v.delegate=self;v.preferredFramesPerSecond=60;v.antialiasingMode=SCNAntialiasingModeMultisampling2X;v.rendersContinuously=YES;v.playing=YES;}
- (void)renderer:(id<SCNSceneRenderer>)r updateAtTime:(NSTimeInterval)time{
 acc+=last?std::min(time-last,1/30.0):0;last=time;
 if(fix){car.repair();fix=false;}
 float kmh=car.speedKmh();
 in.throttle=gas&&kmh<(reverse?30:180)?(reverse?-1:1):0;in.brake=hand?1.2f:brake?1:0;if(hand)in.throttle=0;
 float target=(left?1:right?-1:0)*.5f/(1+kmh/60);in.steer+=(target-in.steer)*.1f;
 while(acc>=Car::DT){car.step(in);acc-=Car::DT;}
 for(auto&p:parts){std::vector<SCNVector3> pos,nor;std::vector<int> idx;
  for(size_t i=0;i+2<p.rest.size();i+=3){V a=Skin(car,p.rest[i]),b=Skin(car,p.rest[i+1]),c=Skin(car,p.rest[i+2]),e=b-a,f=c-a;
   V n={e.y*f.z-e.z*f.y,e.z*f.x-e.x*f.z,e.x*f.y-e.y*f.x};n=n*(1/std::max(n.len(),1e-6f));
   for(V q:{a,b,c}){idx.push_back((int)pos.size());pos.push_back(S3(q));nor.push_back(S3(n));}}
  SCNGeometry*g=[SCNGeometry geometryWithSources:@[[SCNGeometrySource geometrySourceWithVertices:pos.data() count:pos.size()],[SCNGeometrySource geometrySourceWithNormals:nor.data() count:nor.size()]]
   elements:@[[SCNGeometryElement geometryElementWithData:[NSData dataWithBytes:idx.data() length:idx.size()*sizeof(int)] primitiveType:SCNGeometryPrimitiveTypeTriangles primitiveCount:idx.size()/3 bytesPerIndex:sizeof(int)]]];
  g.materials=@[p.mat];p.node.geometry=g;}
 V head=car.n[31].p-car.n[4].p;head.y=0;head=head*(1/std::max(head.len(),1e-4f));float yaw=atan2f(head.x,head.z);
 int corner[4]={0,2,36,38};
 for(int i=0;i<4;i++){V side={head.z,0,-head.x};wheel[i].position=S3(car.n[corner[i]].p+side*(i%2?.15f:-.15f));
  wheel[i].eulerAngles=SCNVector3Make(0,yaw+(i>1?in.steer:0),0);}
 V c=car.center();
 V eye=inside?c+head*-.2f+V{0,.75f,0}:c+head*-9+V{0,3.2f,0};
 cam.position=S3(eye);[cam lookAt:S3(c+head*(inside?12:2)+V{0,.5f,0})];
 dispatch_async(dispatch_get_main_queue(),^{self->speed.text=[NSString stringWithFormat:@"%.0f km/h %@",kmh,self->reverse?@"R":@"D"];});
 // camera and reverse are toggles
}
@end
@interface SceneDelegate:UIResponder<UIWindowSceneDelegate>
@property(nonatomic,strong)UIWindow*window;
@end
@implementation SceneDelegate
- (void)scene:(UIScene*)s willConnectToSession:(UISceneSession*)q options:(UISceneConnectionOptions*)o{
 self.window=[[UIWindow alloc]initWithWindowScene:(UIWindowScene*)s];self.window.rootViewController=[Game new];[self.window makeKeyAndVisible];}
@end
@interface AppDelegate:UIResponder<UIApplicationDelegate>@end
@implementation AppDelegate @end
int main(int c,char**v){@autoreleasepool{return UIApplicationMain(c,v,nil,@"AppDelegate");}}
