// Mesure la montagne du mode Élan : prouve qu'elle est grimpable SANS la relance en l'air (qui reste
// une marge de secours), chiffre la précision demandée par chaque bond.
// Même solveur que scripts/elan.gd. g++ -O2 -ffp-contract=off -pthread -o elan tools/elan.cpp
// ./elan niveau.txt sortie_route.txt
#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <mutex>
#include <queue>
#include <random>
#include <string>
#include <thread>
#include <tuple>
#include <vector>
using namespace std;
const int SP=3; const double DT=1.0/180,RB=.48,G=13,GE=22,VMINI=.35,RELANCE=.88,VCOUR=9,RBU=.95,REBOND=13,CELL=2,X0=-40,Y0=-10;
const int NX=45,NY=80; enum{VOL,PRISE,BULLE};
struct Seg{double ax,ay,bx,by;int m;}; struct Mob{double my,mr;int m;int fri;double dx,dy,dx2,dy2,per,ph,tour,tc,ts,cx,cy,x0,y0,x1,y1;vector<Seg>s;};
struct Rond{double x,y,r,dx,dy,per,ph;}; struct P2{double x,y;};struct Cou{double x0,y0,x1,y1,ux,uy,f,per,ph;};vector<Cou>CU;
double DEX,DEY,BX0,BY0,BX1,BY1,PES,LUNE,VB,VCHUTE,AB,AH,AY0,AY1;
vector<Seg>S;vector<int>Gr[NX*NY];vector<Mob>M;vector<Rond>B,O;vector<P2>BA;
double onde(double t){t-=floor(t);if(t<.5)return 16*t*(.5-t);t-=.5;return -16*t*(.5-t);}
double grav(double y){if(y<106)return G;if(y>112)return G*.5;return G*(1-.5*(y-106)/6);}
double aide(double y){double u=(y-AY0)/(AY1-AY0);if(u<0)u=0;else if(u>1)u=1;return AB+(AH-AB)*u;}
double poids(double y){return GE*PES*(LUNE>0?grav(y)/G:1.0);}
struct St{double bx,by,vx=0,vy=0;int mode=VOL;bool rel=true;int sol=0;double t=0,nx=0,ny=1;int bul=-1,mob=-1;double ox=0,oy=0,air=1;int et=-1;double ett=0;bool pique=false;double use=0,abt=0;int ab=-1;};
inline bool pr(double x,double y,const Seg&s,double r,double&nx,double&ny,double&pen){
  double ux=s.bx-s.ax,uy=s.by-s.ay,wx=x-s.ax,wy=y-s.ay,t=(wx*ux+wy*uy)/(ux*ux+uy*uy);if(t<0)t=0;else if(t>1)t=1;
  wx-=t*ux;wy-=t*uy;double d2=wx*wx+wy*wy;if(d2>=r*r||d2<1e-12)return false;double d=sqrt(d2);nx=wx/d;ny=wy/d;pen=r-d;return true;}
void depart(const St&s,double dx,double dy,double&vx,double&vy){double p=sqrt(dx*dx+dy*dy);dx=dx/p;dy=dy/p;if(p>1)p=1;
  if(s.mode==PRISE){double k=dx*s.nx+dy*s.ny;if(k<.12){dx+=s.nx*(.12-k);dy+=s.ny*(.12-k);double l=sqrt(dx*dx+dy*dy);dx=dx/l;dy=dy/l;}}
  double v=VB*(VMINI+(1-VMINI)*p);if(s.mode==VOL&&s.sol<=0)v=v*RELANCE;vx=dx*v;vy=dy*v;}
void bondir(St&s,double dx,double dy){double vx,vy;depart(s,dx,dy,vx,vy);if(s.mode==VOL&&s.sol<=0)s.rel=false;if(s.mode==BULLE){s.et=s.bul;s.ett=1.6;}
  s.vx=vx;s.vy=vy;s.mode=VOL;s.bul=-1;s.mob=-1;s.sol=0;s.air=0;}
void avancer(St&s){
  s.pique=false;s.t+=1/60.0;double mx[48],my[48];static thread_local vector<P2>pb,po;pb.resize(B.size());po.resize(O.size());
  for(size_t i=0;i<M.size();i++){auto&m=M[i];if(fabs(s.by-m.my)>m.mr&&(int)i!=s.mob){mx[i]=my[i]=1e6;continue;}double o=onde(s.t/m.per+m.ph),o2=onde(s.t/m.per+m.ph+.25);mx[i]=m.dx*o+m.dx2*o2;my[i]=m.dy*o+m.dy2*o2;}
  for(size_t i=0;i<B.size();i++){if(fabs(s.by-B[i].y)>fabs(B[i].dy)+4&&(int)i!=s.bul){pb[i]={1e6,1e6};continue;}double o=onde(s.t/B[i].per+B[i].ph);pb[i]={B[i].x+B[i].dx*o,B[i].y+B[i].dy*o};}
  for(size_t i=0;i<O.size();i++){if(fabs(s.by-O[i].y)>fabs(O[i].dy)+4){po[i]={1e6,1e6};continue;}double o=onde(s.t/O[i].per+O[i].ph);po[i]={O[i].x+O[i].dx*o,O[i].y+O[i].dy*o};}
  if(s.ett>0)s.ett-=1/60.0;
  if(s.abt>0)s.abt-=1/60.0;
  auto ours=[&]{for(size_t i=0;i<O.size();i++){double x=s.bx-po[i].x,y=s.by-po[i].y,r=O[i].r+RB,d2=x*x+y*y;if(d2<r*r&&d2>1e-9){double d=sqrt(d2);s.bx+=x/d*(r-d);s.by+=y/d*(r-d);s.vx=x/d*8;s.vy=y/d*8+2.5;s.mode=VOL;s.mob=-1;s.sol=0;s.air=0;s.rel=true;s.pique=true;return;}}};
  if(s.mode==PRISE){double x=s.ox,y=s.oy;if(s.mob>=0){auto&m=M[s.mob];if(m.tour!=0){double rx=s.ox-m.cx,ry=s.oy-m.cy;s.ox=m.cx+rx*m.tc-ry*m.ts;s.oy=m.cy+rx*m.ts+ry*m.tc;rx=s.nx;s.nx=rx*m.tc-s.ny*m.ts;s.ny=rx*m.ts+s.ny*m.tc;x=s.ox;y=s.oy;}x+=mx[s.mob];y+=my[s.mob];if(m.fri){s.use+=1/60.0;if(s.use>1.7){s.ab=s.mob;s.abt=2.5;s.use=0;s.mode=VOL;s.mob=-1;return;}}}s.bx+=(x-s.bx)*.4;s.by+=(y-s.by)*.4;ours();return;}
  if(s.mode==BULLE){s.bx+=(pb[s.bul].x-s.bx)*.3;s.by+=(pb[s.bul].y-s.by)*.3;return;}
  if(s.sol>0)s.sol--;
  double nx,ny,pen;
  auto agr=[&](int mob){s.mode=PRISE;s.mob=mob;s.nx=nx;s.ny=ny;s.ox=s.bx+nx*pen;s.oy=s.by+ny*pen;if(mob>=0){s.ox-=mx[mob];s.oy-=my[mob];}s.vx=s.vy=0;s.rel=true;s.use=0;};
  auto touche=[&](int m,int mob){double vn=s.vx*nx+s.vy*ny;if(m!=3&&m!=4&&m<6){if(vn<0)agr(mob);return;}
    s.bx+=nx*pen;s.by+=ny*pen;if(m==3&&ny>.4){s.sol=8;s.rel=true;s.nx=nx;s.ny=ny;}if(vn>=0)return;
    if(m==4){double v=-vn*.9;if(v<REBOND)v=REBOND;s.vx+=(v-vn)*nx;s.vy+=(v-vn)*ny;s.rel=true;return;}
    s.vx-=vn*nx;s.vy-=vn*ny;double f=m==3?.02:(m==6?.022:0.0);s.vx-=s.vx*f;s.vy-=s.vy*f;};
  auto cel=[&]()->vector<int>*{int i=(int)floor((s.bx-X0)/CELL),j=(int)floor((s.by-Y0)/CELL);return(i>=0&&j>=0&&i<NX&&j<NY)?&Gr[j*NX+i]:nullptr;};
  for(int q=0;q<SP;q++){s.air+=DT;s.vy-=poids(s.by)*DT;for(auto&c:CU)if(s.bx>c.x0&&s.bx<c.x1&&s.by>c.y0&&s.by<c.y1&&(c.per<=0||onde(s.t/c.per+c.ph)>0)&&s.vx*c.ux+s.vy*c.uy<VCOUR){s.vx+=c.ux*c.f*DT;s.vy+=c.uy*c.f*DT;}if(s.vy<-VCHUTE)s.vy=-VCHUTE;s.bx+=s.vx*DT;s.by+=s.vy*DT;ours();
    for(size_t i=0;i<B.size();i++){if((int)i==s.et&&s.ett>0)continue;double x=s.bx-pb[i].x,y=s.by-pb[i].y;if(x*x+y*y<RBU*RBU){s.mode=BULLE;s.bul=i;s.vx=s.vy=0;s.rel=true;return;}}
    if(auto*c=cel())for(int id:*c)if(pr(s.bx,s.by,S[id],RB,nx,ny,pen)){touche(S[id].m,-1);if(s.mode!=VOL)return;}
    for(size_t a=0;a<M.size();a++){auto&m=M[a];if((int)a==s.ab&&s.abt>0)continue;double x=s.bx-mx[a],y=s.by-my[a];if(x>m.x0&&x<m.x1&&y>m.y0&&y<m.y1)for(auto&sg:m.s)if(pr(s.bx-mx[a],s.by-my[a],sg,RB,nx,ny,pen)){touche(m.m,a);if(s.mode!=VOL)return;}}
    if(s.vy>0||s.air<.15)continue;double ai=aide(s.by);
    if(auto*c=cel())for(int id:*c){int m=S[id].m;if(m!=3&&m!=4&&m<6&&pr(s.bx,s.by,S[id],RB+ai,nx,ny,pen)&&ny>.15){pen-=ai;agr(-1);return;}}
    for(size_t a=0;a<M.size();a++){auto&m=M[a];if((int)a==s.ab&&s.abt>0)continue;double x=s.bx-mx[a],y=s.by-my[a];if(m.m!=4&&x>m.x0&&x<m.x1&&y>m.y0&&y<m.y1)for(auto&sg:m.s)if(pr(s.bx-mx[a],s.by-my[a],sg,RB+ai,nx,ny,pen)&&ny>.15){pen-=ai;agr(a);return;}}
  }}
double rd(FILE*f){long long v;if(fscanf(f,"%lld",&v)!=1)exit(1);double d;memcpy(&d,&v,8);return d;}
const int NA=60,NP=9; // directions tous les 4 degrés, de -30 à 210 ; forces 0.2 à 1
struct Arr{int n=-1;float x=0,y=0;int im=0;}; struct Noeud{St s;Arr a[NA][NP];int att=-1;bool bouge=false;};
void dir(int i,int j,double&dx,double&dy){double t=(-28+4*i)*M_PI/180,p=.2+.1*j;dx=(float)(cos(t)*p);dy=(float)(sin(t)*p);}
double proba(const Noeud&n,int i,int j){const Arr&c=n.a[i][j];if(c.n<0)return 0;double w=0,ok=0;
  for(int u=-2;u<=2;u++)for(int v=-2;v<=2;v++){int a=i+u,b=min(NP-1,max(0,j+v));if(a<0||a>=NA)continue;double k=exp(-.5*(u*u+v*v)*1.4);w+=k;const Arr&q=n.a[a][b];if(q.n>=0&&hypot(q.x-c.x,q.y-c.y)<1.6&&q.y>c.y-1)ok+=k;}
  return ok/w;}
int main(int c,char**v){
  FILE*f=fopen(v[1],"r");int n;for(double*d:{&DEX,&DEY,&BX0,&BY0,&BX1,&BY1,&PES,&LUNE,&VB,&VCHUTE,&AB,&AH,&AY0,&AY1})*d=rd(f);if(fscanf(f,"%d",&n)!=1)return 1;auto cl=[](double a,int hi){return max(0,min(hi,(int)floor(a/CELL)));};
  for(int i=0;i<n;i++){Seg s;s.ax=rd(f);s.ay=rd(f);s.bx=rd(f);s.by=rd(f);if(fscanf(f,"%d",&s.m)!=1)return 1;S.push_back(s);
    for(int j=cl(min(s.ay,s.by)-.8-Y0,NY-1);j<=cl(max(s.ay,s.by)+.8-Y0,NY-1);j++)for(int k=cl(min(s.ax,s.bx)-.8-X0,NX-1);k<=cl(max(s.ax,s.bx)+.8-X0,NX-1);k++)Gr[j*NX+k].push_back(i);}
  int nm;if(fscanf(f,"%d",&nm)!=1)return 1;for(int i=0;i<nm;i++){Mob m;int k;if(fscanf(f,"%d %d",&m.m,&m.fri)!=2)return 1;for(double*d:{&m.dx,&m.dy,&m.dx2,&m.dy2,&m.per,&m.ph,&m.tour,&m.tc,&m.ts,&m.cx,&m.cy})*d=rd(f);if(fscanf(f,"%d",&k)!=1)return 1;m.x0=m.y0=1e9;m.x1=m.y1=-1e9;
    for(int j=0;j<k;j++){Seg s;s.ax=rd(f);s.ay=rd(f);s.bx=rd(f);s.by=rd(f);s.m=m.m;m.s.push_back(s);m.x0=min(m.x0,s.ax);m.x1=max(m.x1,s.ax);m.y0=min(m.y0,s.ay);m.y1=max(m.y1,s.ay);}m.x0-=.8;m.y0-=.8;m.x1+=.8;m.y1+=.8;m.my=(m.y0+m.y1)/2;m.mr=(m.y1-m.y0)/2+fabs(m.dy)+fabs(m.dy2)+3;M.push_back(m);}
  if(fscanf(f,"%d",&n)!=1)return 1;while(n--){Rond r;r.x=rd(f);r.y=rd(f);r.r=0;r.dx=rd(f);r.dy=rd(f);r.per=rd(f);r.ph=rd(f);B.push_back(r);}
  if(fscanf(f,"%d",&n)!=1)return 1;while(n--){Rond r;r.x=rd(f);r.y=rd(f);r.r=rd(f);r.dx=rd(f);r.dy=rd(f);r.per=rd(f);r.ph=rd(f);O.push_back(r);}
  if(fscanf(f,"%d",&n)!=1)return 1;while(n--){P2 p;p.x=rd(f);p.y=rd(f);BA.push_back(p);} if(fscanf(f,"%d",&n)!=1)return 1;while(n--){Cou c;for(double*d:{&c.x0,&c.y0,&c.x1,&c.y1,&c.ux,&c.uy,&c.f,&c.per,&c.ph})*d=rd(f);CU.push_back(c);}
  vector<Noeud*>N;map<tuple<int,int,int,int>,int>K;mutex mu;
  auto cle=[](const St&s){int k=s.mode==PRISE?(int)floor(atan2(s.ny,s.nx)*4/M_PI+4.5)%8:s.mode==BULLE?8:9;int mv=s.mob>=0?s.mob+1:0;bool m=(s.mob>=0&&(M[s.mob].dx!=0||M[s.mob].dy!=0))||(s.mode==BULLE&&(B[s.bul].dx!=0||B[s.bul].dy!=0));for(auto&o:O)if((o.dx!=0||o.dy!=0)&&hypot(o.x-s.bx,o.y-s.by)<5)m=true;for(auto&c:CU)if(c.per>0&&s.bx>c.x0-7&&s.bx<c.x1+7&&s.by>c.y0-5&&s.by<c.y1+3)m=true;int ph=m?((int)(s.t/1.0))%8:0;
    if(s.mode==BULLE&&s.bul>=0)return make_tuple(1000+s.bul,0,8,ph);if(s.mob>=0&&(M[s.mob].dx!=0||M[s.mob].dy!=0)){double u=s.t/M[s.mob].per;return make_tuple((int)floor(s.ox*2),(int)floor(s.oy*2),k+10*mv,(int)floor((u-floor(u))*8));}return make_tuple((int)floor(s.bx*2),(int)floor(s.by*2),k+10*mv,ph);};
  auto cle_mobile=[](const St&s){if(s.mob>=0&&(M[s.mob].dx!=0||M[s.mob].dy!=0||M[s.mob].tour!=0))return true;if(s.mode==BULLE&&(B[s.bul].dx!=0||B[s.bul].dy!=0))return true;for(auto&o:O)if((o.dx!=0||o.dy!=0)&&hypot(o.x-s.bx,o.y-s.by)<5)return true;for(auto&c:CU)if(c.per>0&&s.bx>c.x0-7&&s.bx<c.x1+7&&s.by>c.y0-5&&s.by<c.y1+3)return true;return false;};
  St s0;s0.bx=DEX;s0.by=DEY;for(int i=0;i<120;i++)avancer(s0);auto*n0=new Noeud;n0->s=s0;N.push_back(n0);K[cle(s0)]=0;
  atomic<size_t>nx(0);atomic<int>act(0);
  auto arrive=[](const St&s){return s.mode==PRISE&&s.bx>=BX0&&s.bx<BX1&&s.by>=BY0&&s.by<BY1;};
  auto work=[&]{while(true){size_t id;Noeud*no;{unique_lock<mutex>l(mu);if(nx>=N.size()){if(act==0)return;l.unlock();this_thread::yield();continue;}id=nx++;no=N[id];act++;}
      if(!arrive(no->s)&&get<3>(cle(no->s))+(cle_mobile(no->s)?1:0)>0){St s=no->s;auto k0=cle(s);for(int k=0;k<200&&s.mode!=VOL&&(k<40||cle(s)==k0);k++)avancer(s);if(s.mode!=VOL){lock_guard<mutex>l(mu);auto k=cle(s);auto it=K.find(k);int me;if(it==K.end()){me=N.size();auto*nn=new Noeud;nn->s=s;N.push_back(nn);K[k]=me;}else me=it->second;no->att=me;}}
      if(!arrive(no->s))for(int i=0;i<NA;i++)for(int j=0;j<NP;j++){St s=no->s;double dx,dy;dir(i,j,dx,dy);bondir(s,dx,dy);int im=0;bool mort=false;
        for(;im<240;){avancer(s);im++;if(s.pique||s.by<-5||fabs(s.bx)>38){mort=true;break;}if(s.mode!=VOL||s.sol>0)break;}
        if(mort||(s.mode==VOL&&s.sol<=0))continue;
        for(int k=0;k<30;k++){avancer(s);im++;if(s.pique){mort=true;break;}}   // le temps de viser
        if(mort||(s.mode==VOL&&s.sol<=0))continue;
        lock_guard<mutex>l(mu);auto k=cle(s);auto it=K.find(k);int me;if(it==K.end()){me=N.size();auto*nn=new Noeud;nn->s=s;N.push_back(nn);K[k]=me;}else me=it->second;
        no->a[i][j]={me,(float)s.bx,(float)s.by,im};}
      {lock_guard<mutex>l(mu);act--;}}};
  vector<thread>T;for(int i=0;i<4;i++)T.emplace_back(work);for(auto&t:T)t.join();
  // plus court chemin : peu de bonds, et des bonds tolérants
  vector<double>D(N.size(),1e9);vector<array<int,3>>pa(N.size(),array<int,3>{-1,0,0});priority_queue<pair<double,int>,vector<pair<double,int>>,greater<pair<double,int>>>q;D[0]=0;q.push({0,0});int fin=-1,haut=0;
  vector<vector<int>>inv(N.size());
  while(!q.empty()){auto[d,u]=q.top();q.pop();if(d>D[u])continue;if(N[u]->s.by>N[haut]->s.by)haut=u;if(arrive(N[u]->s)&&fin<0)fin=u;
    if(int w=N[u]->att;w>=0){inv[w].push_back(u);if(d+.1<D[w]){D[w]=d+.1;pa[w]={u,-1,0};q.push({d+.1,w});}}
    for(int i=0;i<NA;i++)for(int j=0;j<NP;j++){int w=N[u]->a[i][j].n;if(w<0)continue;inv[w].push_back(u);double p=proba(*N[u],i,j);if(p<.05)continue;double e=d+.5-2.0*log(p);if(e<D[w]){D[w]=e;pa[w]={u,i,j};q.push({e,w});}}}
  printf("%s : %zu appuis, plus haut %.1f (x %.1f)\n",fin>=0?"SOMMET":"BLOQUE",N.size(),N[haut]->s.by,N[haut]->s.bx);
  if(fin>=0){vector<char>R(N.size(),0);vector<int>st;for(size_t i=0;i<N.size();i++)if(arrive(N[i]->s)){R[i]=1;st.push_back(i);}while(!st.empty()){int u=st.back();st.pop_back();for(int w:inv[u])if(!R[w]){R[w]=1;st.push_back(w);}}
    int pg=0;for(size_t i=0;i<N.size();i++)if(!R[i]&&pg++<8)printf("  piège %.1f %.1f\n",N[i]->s.bx,N[i]->s.by);printf("pièges : %d\n",pg);}
  vector<int>P;for(int x=fin>=0?fin:haut;x>=0;x=pa[x][0])P.push_back(x);reverse(P.begin(),P.end());
  // la partie est rejouée d'une traite pour des positions exactes, puis reprise par le jeu (tools/verifier_elan.gd)
  FILE*o=fopen(v[2],"w");auto h=[](double d){long long x;memcpy(&x,&d,8);return x;};double cum=1;size_t ib=0;
  for(size_t k=0;k+1<P.size();k++){auto[u,i,j]=pa[P[k+1]];if(i<0)continue;double p=proba(*N[u],i,j);St s=N[u]->s;double dx,dy;dir(i,j,dx,dy);double x0=s.bx,y0=s.by;bondir(s,dx,dy);int im=0;
    for(;im<240;im++){avancer(s);if(s.mode!=VOL||s.sol>0)break;}
    printf("%2zu  %6.2f %6.2f -> %6.2f %6.2f  %3d deg force %.1f  reussite %3.0f%%  %s\n",k+1,x0,y0,N[P[k+1]]->s.bx,N[P[k+1]]->s.by,-28+4*i,.2+.1*j,p*100,N[P[k+1]]->s.mode==BULLE?"bulle":N[P[k+1]]->s.mode==VOL?"glisse":N[P[k+1]]->s.mob>=0?"mobile":"");cum*=p;
    while(ib<BA.size()&&N[P[k+1]]->s.by>=BA[ib].y-.8&&hypot(N[P[k+1]]->s.bx-BA[ib].x,N[P[k+1]]->s.by-BA[ib].y)<4){printf("---- balise %zu : depuis la precedente %.0f%% d'une traite\n",ib,cum*100);cum=1;ib++;}}
  printf("dernier troncon %.0f%%\n",cum*100);
  // joueurs simulés, SANS relance en l'air : visée imprécise, retour à la dernière balise 7 m plus bas
  if(fin>=0){vector<double>V(N.size(),1e9);
    for(size_t u=0;u<N.size();u++)if(arrive(N[u]->s))V[u]=0;
    vector<vector<tuple<int,int,int,double>>>E(N.size());for(size_t u=0;u<N.size();u++)for(int i=0;i<NA;i++)for(int j=0;j<NP;j++){int w=N[u]->a[i][j].n;if(w<0||w==(int)u)continue;double p=proba(*N[u],i,j);if(p>.1)E[u].push_back({w,i,j,.5-3*log(p)});}
    for(bool ch=true;ch;){ch=false;for(size_t u=0;u<N.size();u++){if(int w=N[u]->att;w>=0&&V[w]+.15<V[u]-1e-9){V[u]=V[w]+.15;ch=true;}for(auto&[w,i,j,co]:E[u])if(V[w]+co<V[u]-1e-9){V[u]=V[w]+co;ch=true;}}}
    const int NZ=BA.size()+1;string mieux;int mieuxn=9999;
    // le joueur regarde la trajectoire affichée : il essaie 150 visées et garde celle dont les voisines marchent aussi
    vector<vector<int>>etage(140);for(size_t q=0;q<N.size();q++)if(V[q]<1e8)etage[max(0,min(139,(int)N[q]->s.by))].push_back(q);
    auto valeur=[&](const St&s){auto it=K.find(cle(s));if(it!=K.end()&&V[it->second]<1e8)return V[it->second];double m=1e9,r=60;int ey=max(1,min(138,(int)s.by));for(int e=ey-1;e<=ey+1;e++)for(int q:etage[e]){double d=hypot(N[q]->s.bx-s.bx,N[q]->s.by-s.by)+(N[q]->s.nx*s.nx+N[q]->s.ny*s.ny<.7);if(d<m){m=d;r=V[q];}}return r;};
    auto viser=[&](const St&s,int&bi,int&bj)->double{static thread_local double v[NA/2][5];double ici=valeur(s);for(int i=0;i<NA/2;i++)for(int j=0;j<5;j++){v[i][j]=-3;St q=s;double dx,dy;dir(2*i,2*j,dx,dy);bondir(q,dx,dy);int im=0;for(;im<240;im++){avancer(q);if(q.pique||q.by<-5||fabs(q.bx)>38||q.mode!=VOL||q.sol>0)break;}
        if(q.pique||(q.mode==VOL&&q.sol<=0))continue;for(int k=0;k<30;k++)avancer(q);double g=ici-(arrive(q)?0:valeur(q));v[i][j]=fabs(g)<.4?-.5:max(-6.0,min(6.0,g));}
      double m=-1e9;for(int i=0;i<NA/2;i++)for(int j=0;j<5;j++){int a=max(0,j-1),b=min(4,j+1);double e=.4*v[i][j]+.2*v[max(0,i-1)][j]+.2*v[min(NA/2-1,i+1)][j]+.1*v[i][a]+.1*v[i][b];if(e>m){m=e;bi=2*i;bj=2*j;}}return m;};
    struct Bilan{double sa,sp;vector<double>bo=vector<double>(40),re=bo;double tps=0;int perdu=0;}bl[4]={{.5,.01},{4,.08},{6,.12},{9,.16}};const int R=12;vector<thread>TT;
    for(auto&z:bl)TT.emplace_back([&,pb=&z]{Bilan&L=*pb;mt19937 g(5);normal_distribution<double>ga;
      const int RR=L.sa<1?36:R;for(int k=0;k<RR;k++){St s=N[0]->s,sb=s;int b=-1,nb=0,colle=0,at=0,nat=0;double vmin=1e9;string rte;double avx=0,avy=0;bool propre=true;for(;nb<300&&!arrive(s);nb++){int zo=b+1;L.bo[zo]++;int i=0,j=0;double ici=valeur(s);if(ici<vmin-.4){vmin=ici;colle=0;}else colle++;if(colle>=12&&getenv("COLLE")&&colle%50==12)fprintf(stderr,"colle %.1f %.1f mode %d n %.2f %.2f V %.1f\n",s.bx,s.by,s.mode,s.nx,s.ny,ici);
          if(colle>=12&&g()%4==0){i=g()%NA;j=4+g()%5;}else if(viser(s,i,j)<.25&&cle_mobile(s)&&s.mode!=VOL&&g()%8){for(int q=0;q<20&&s.mode!=VOL;q++){avancer(s);L.tps+=1/60.0;at++;}nb--;if(++nat<4000)continue;}   // il attend le bon moment ; lassé, il tente autre chose
          double t=(-28+4*i)*M_PI/180+ga(g)*L.sa*M_PI/180,p=min(1.0,max(.05,.2+.1*j+ga(g)*L.sp)),ax=cos(t)*p,ay=sin(t)*p;avx=s.bx;avy=s.by;bondir(s,ax,ay);int im=0;bool ret=false;
          for(;im<900;im++){avancer(s);if((b>=0&&s.by<BA[b].y-7)||s.by<-5||fabs(s.bx)>38){ret=true;break;}if(s.mode!=VOL||s.sol>0){for(int q=0;q<30;q++)avancer(s),im++;if(s.mode!=VOL||s.sol>0)break;}}
          L.tps+=(im+60)/60.0;if(im>=900)ret=true;if(ret){propre=false;vmin=1e9;L.re[zo]++;double t0=s.t;s=sb;s.t=t0;s.et=-1;s.ett=0;for(int q=0;q<20;q++)avancer(s);continue;}
          char l[200];if(at){snprintf(l,200,"0 0 %d %.17g %.17g\n",at,avx,avy);rte+=l;at=0;}snprintf(l,200,"%lld %lld %d %.17g %.17g\n",h(ax),h(ay),im+1,s.bx,s.by);rte+=l;
          for(size_t q=0;q<BA.size();q++)if((int)q>b&&s.mode==PRISE&&hypot(s.bx-BA[q].x,s.by-BA[q].y-.48)<1.8){b=q;sb=s;}}
        if(nb>=300)L.perdu++;else if(propre&&L.sa<1){lock_guard<mutex>l(mu);if(nb<mieuxn){mieuxn=nb;mieux=rte;}}}});
    for(auto&t:TT)t.join();
    for(auto&L:bl){printf("joueur a %.1f deg / %.0f%% : %.1f min, non finis %d/%d ; retours apres chaque lanterne",L.sa,L.sp*100,L.tps/(L.sa<1?36:R)/60,L.perdu,L.sa<1?36:R);for(int z=0;z<NZ;z++)printf(" %.1f",L.re[z]/(L.sa<1?36:R));printf(" ; bonds");for(int z=0;z<NZ;z++)printf(" %.0f",L.bo[z]/(L.sa<1?36:R));puts("");}
  fputs(mieux.c_str(),o);printf("partie témoin : %d bonds\n",mieuxn);}
  fclose(o);o=fopen((string(v[1])+".appuis").c_str(),"w");for(auto*x:N)fprintf(o,"%g %g %d\n",x->s.bx,x->s.by,x->s.mode);fclose(o);
}
