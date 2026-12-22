// Explorateur hors-ligne : prouve que la montagne est grimpable et écrit une partie rejouable.
// Même solveur que scripts/physique.gd. g++ -O2 -ffp-contract=off -pthread -o explore tools/explore.cpp
// ./explore niveau.txt secondes sortie.txt [x y (départ)] [yfin] [vitesse max du doigt m/s]
#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <mutex>
#include <random>
#include <thread>
#include <vector>
using namespace std;
const int SP=8; const double DT=1.0/480,RB=.48,RH=.26,MB=1,MH=.1,KR=420,CR=24,FMAX=40,G=13,PORTEE=1.95,VMAX=24,CELL=2,X0=-40,Y0=-10;
const int NX=45,NY=80;
const double MUH[]={1.7,1.8,1.3,.22,1.2,1.6},MUB[]={.55,.6,.45,.06,.5,.6},REB[]={0,0,.05,0,.92,0};
double VCIBLE=.26;
struct Seg{double ax,ay,bx,by;int m;};
struct Mob{int m;double dx,dy,per,ph,x0,y0,x1,y1;vector<Seg>s;};
vector<Seg> S; vector<int> Gr[NX*NY]; vector<Mob> M;
double onde(double t){t-=floor(t);if(t<.5)return 16*t*(.5-t);t-=.5;return -16*t*(.5-t);}
double grav(double y){if(y<106)return G;if(y>112)return G*.5;return G*(1-.5*(y-106)/6);}
struct St{double bx,by,bvx,bvy,hx,hy,hvx,hvy,cx,cy;int im;};
struct Mv{double ox,oy,vx,vy;};
inline bool pr(double x,double y,const Seg&s,double r,double&nx,double&ny,double&pen){
  double ux=s.bx-s.ax,uy=s.by-s.ay,wx=x-s.ax,wy=y-s.ay,t=(wx*ux+wy*uy)/(ux*ux+uy*uy);
  if(t<0)t=0;else if(t>1)t=1; wx-=t*ux;wy-=t*uy;double d2=wx*wx+wy*wy;if(d2>=r*r||d2<1e-12)return false;
  double d=sqrt(d2);nx=wx/d;ny=wy/d;pen=r-d;return true;}
inline void rep(double&px,double&py,double&pvx,double&pvy,double nx,double ny,double pen,double mx,double my,double e0,double mu,bool corps){
  px+=nx*pen;py+=ny*pen;double vx=pvx-mx,vy=pvy-my,vn=vx*nx+vy*ny;if(vn>=0)return;
  double e=(corps&&vn<-1.5)?e0:0.0;double jn=-vn*(1.0+e);double vt=-vx*ny+vy*nx,jt=-vt,lim=mu*-vn;
  if(jt>lim)jt=lim;else if(jt<-lim)jt=-lim;pvx+=jn*nx-jt*ny;pvy+=jn*ny+jt*nx;}
void pas(St&s,double tx,double ty){
  s.im++;double ex=tx-s.cx,ey=ty-s.cy,d=sqrt(ex*ex+ey*ey);if(d>.26){ex=ex*.26/d;ey=ey*.26/d;}
  double ix=ex/SP,iy=ey/SP;Mv mv[16];int k=0;
  for(auto&m:M){double t=s.im/(60.0*m.per)+m.ph,o=onde(t),o2=onde(t+1.0/(60.0*m.per));mv[k++]={m.dx*o,m.dy*o,m.dx*(o2-o)*60.0,m.dy*(o2-o)*60.0};}
  for(int q=0;q<SP;q++){s.cx+=ix;s.cy+=iy;double g=grav(s.by);
    double fx=KR*(s.cx-(s.hx-s.bx))-CR*(s.hvx-s.bvx),fy=KR*(s.cy-(s.hy-s.by))-CR*(s.hvy-s.bvy),f=sqrt(fx*fx+fy*fy);
    if(f>FMAX){fx=fx*FMAX/f;fy=fy*FMAX/f;}
    s.hvx+=fx/MH*DT;s.hvy+=(fy/MH-g*.3)*DT;s.bvx-=fx/MB*DT;s.bvy-=(fy/MB+g)*DT;
    double v=sqrt(s.bvx*s.bvx+s.bvy*s.bvy);if(v>VMAX){s.bvx=s.bvx*VMAX/v;s.bvy=s.bvy*VMAX/v;}
    v=sqrt(s.hvx*s.hvx+s.hvy*s.hvy);if(v>VMAX*1.5){s.hvx=s.hvx*VMAX*1.5/v;s.hvy=s.hvy*VMAX*1.5/v;}
    s.bx+=s.bvx*DT;s.by+=s.bvy*DT;s.hx+=s.hvx*DT;s.hy+=s.hvy*DT;double nx,ny,pen;
    int i=(int)floor((s.bx-X0)/CELL),j=(int)floor((s.by-Y0)/CELL);
    if(i>=0&&j>=0&&i<NX&&j<NY)for(int id:Gr[j*NX+i])if(pr(s.bx,s.by,S[id],RB,nx,ny,pen))rep(s.bx,s.by,s.bvx,s.bvy,nx,ny,pen,0,0,REB[S[id].m],MUB[S[id].m],true);
    for(size_t a=0;a<M.size();a++){auto&m=M[a];double x=s.bx-mv[a].ox,y=s.by-mv[a].oy;if(x>m.x0&&x<m.x1&&y>m.y0&&y<m.y1)for(auto&sg:m.s)if(pr(s.bx-mv[a].ox,s.by-mv[a].oy,sg,RB,nx,ny,pen))rep(s.bx,s.by,s.bvx,s.bvy,nx,ny,pen,mv[a].vx,mv[a].vy,REB[m.m],MUB[m.m],true);}
    i=(int)floor((s.hx-X0)/CELL),j=(int)floor((s.hy-Y0)/CELL);
    if(i>=0&&j>=0&&i<NX&&j<NY)for(int id:Gr[j*NX+i])if(pr(s.hx,s.hy,S[id],RH,nx,ny,pen))rep(s.hx,s.hy,s.hvx,s.hvy,nx,ny,pen,0,0,0,MUH[S[id].m],false);
    for(size_t a=0;a<M.size();a++){auto&m=M[a];double x=s.hx-mv[a].ox,y=s.hy-mv[a].oy;if(x>m.x0&&x<m.x1&&y>m.y0&&y<m.y1)for(auto&sg:m.s)if(pr(s.hx-mv[a].ox,s.hy-mv[a].oy,sg,RH,nx,ny,pen))rep(s.hx,s.hy,s.hvx,s.hvy,nx,ny,pen,mv[a].vx,mv[a].vy,0,MUH[m.m],false);}
  }}
double rd(FILE*f){long long v;if(fscanf(f,"%lld",&v)!=1)exit(1);double d;memcpy(&d,&v,8);return d;}
struct Act{float tx,ty;int n;}; struct Node{St s;int par;Act a;int vis;};
int main(int c,char**v){
  FILE*f=fopen(v[1],"r");int n;fscanf(f,"%d",&n);
  for(int i=0;i<n;i++){Seg s;s.ax=rd(f);s.ay=rd(f);s.bx=rd(f);s.by=rd(f);fscanf(f,"%d",&s.m);S.push_back(s);
    auto cl=[](double a,int hi){int k=(int)floor(a/CELL);return max(0,min(hi,k));};
    for(int j=cl(min(s.ay,s.by)-.6-Y0,NY-1);j<=cl(max(s.ay,s.by)+.6-Y0,NY-1);j++)for(int k=cl(min(s.ax,s.bx)-.6-X0,NX-1);k<=cl(max(s.ax,s.bx)+.6-X0,NX-1);k++)Gr[j*NX+k].push_back(i);}
  int nm;fscanf(f,"%d",&nm);for(int i=0;i<nm;i++){Mob m;fscanf(f,"%d",&m.m);m.dx=rd(f);m.dy=rd(f);m.per=rd(f);m.ph=rd(f);int k;fscanf(f,"%d",&k);m.x0=m.y0=1e9;m.x1=m.y1=-1e9;
    for(int j=0;j<k;j++){Seg s;s.ax=rd(f);s.ay=rd(f);s.bx=rd(f);s.by=rd(f);s.m=m.m;m.s.push_back(s);m.x0=min(m.x0,s.ax);m.x1=max(m.x1,s.ax);m.y0=min(m.y0,s.ay);m.y1=max(m.y1,s.ay);}
    m.x0-=.6;m.y0-=.6;m.x1+=.6;m.y1+=.6;M.push_back(m);}
  double dur=atof(v[2]);double sx=c>4?atof(v[4]):0,sy=c>5?atof(v[5]):.5,yfin=c>6?atof(v[6]):116;double vd=c>7?atof(v[7]):12;
  St s0{sx,sy,0,0,sx+.9,sy+.9,0,0,.9,.9,0};
  vector<Node> N;map<long long,int> A;vector<int> cells;mutex mu;atomic<bool> fin(false);atomic<long> R(0);
  auto key=[](const St&s){long long a=(long long)floor((s.bx+40)*2),b=(long long)floor((s.by+10)*2);int p=s.by>88?(s.im/70)%6:0;int q=(s.hx>s.bx)+2*(s.hy>s.by);double sp=s.bvx*s.bvx+s.bvy*s.bvy;return ((a*400+b)*6+p)*8+q+4*(sp>9);};
  N.push_back({s0,-1,{},0});A[key(s0)]=0;cells.push_back(0);
  // hauteur atteinte la plus haute : on favorise le front
  double best=sy;int bi=0,gagne=-1;auto t0=chrono::steady_clock::now();
  auto el=[&]{return chrono::duration<double>(chrono::steady_clock::now()-t0).count();};
  vector<double> firstT(80,-1);
  auto work=[&](int sd){mt19937 g(sd);uniform_real_distribution<double>U(0,1);
    while(!fin&&el()<dur){int id;St s;
      {lock_guard<mutex>l(mu);double bw=-1;id=0;for(int k=0;k<24;k++){int x=cells[(size_t)(U(g)*cells.size())];double w=exp((N[x].s.by-min(best,yfin))/2.5)/(1+.15*N[x].vis)*(.3+U(g));if(w>bw){bw=w;id=x;}}N[id].vis++;s=N[id].s;}
      int par=id;
      for(int step=0;step<4&&!fin;step++){double r=PORTEE*sqrt(U(g)),t=U(g)*6.283185307;Act a{(float)(r*cos(t)),(float)(r*sin(t)),4+(int)(U(g)*34)};
        if(U(g)<.3){a.tx=(float)(PORTEE*.995*cos(t));a.ty=(float)(PORTEE*.995*sin(t));}
        for(int k=0;k<a.n;k++){double ex=a.tx-s.cx,ey=a.ty-s.cy,d=sqrt(ex*ex+ey*ey),m=vd/60;if(d>m){ex=ex*m/d;ey=ey*m/d;}pas(s,s.cx+ex,s.cy+ey);}
        R++;if(!(s.by>-5)||fabs(s.bx)>32)break;
        lock_guard<mutex>l(mu);auto K=key(s);auto it=A.find(K);
        N.push_back({s,par,a,0});int me=N.size()-1;par=me;
        if(it==A.end()){A[K]=me;cells.push_back(me);if(s.by>best){best=s.by;bi=me;int z=(int)(best/2);for(int q=z;q>=0&&firstT[q]<0;q--)firstT[q]=el();}}
        if((yfin>=113?(fabs(s.bx-1.9)<3&&s.by>113.5&&s.by<117.5):s.by>yfin)&&!fin){gagne=me;fin=true;}
      }}};
  vector<thread>T;for(int i=0;i<4;i++)T.emplace_back(work,i+1);for(auto&t:T)t.join();
  int e=gagne>=0?gagne:bi;printf("%s best=%.2f x=%.2f t=%.1f rollouts=%ld frames=%d\n",gagne>=0?"SOMMET":"BLOQUE",N[e].s.by,N[e].s.bx,el(),R.load(),N[e].s.im);
  for(int i=0;i<70;i++)if(firstT[i]>=0)printf("%d:%.1f ",i*2,firstT[i]);puts("");
  vector<int>P;for(int x=e;x>=0;x=N[x].par)P.push_back(x);reverse(P.begin(),P.end());
  FILE*o=fopen(v[3],"w");auto h=[](double d){long long v;memcpy(&v,&d,8);return v;}; // bits exacts : la lecture décimale de Godot arrondit
  for(int x:P)fprintf(o,"%lld %lld %d %.17g %.17g %d\n",h(N[x].a.tx),h(N[x].a.ty),N[x].par<0?0:N[x].a.n,N[x].s.bx,N[x].s.by,N[x].s.im);fclose(o);
  // carte des cellules visitées
  o=fopen("/tmp/cells.txt","w");for(int x:cells)fprintf(o,"%g %g\n",N[x].s.bx,N[x].s.by);fclose(o);
}
