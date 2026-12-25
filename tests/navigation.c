#include "../NavigationRules.h"
int verifyGlassNavigation(void){
    int checks=0;
    const int groups[][4]={
        {570024,570142,570013,1}, // supplied settings page
        {570013,570142,570024,1}, // rows reordered
        {570142,570013,0,1},      // no header
        {570024,570013,0,1},      // no switch
        {570020,570002,0,0},      // general
        {570025,570040,570041,0}, // configuration backups
        {570023,570149,570137,0}, // enhancements
        {570024,570142,0,0},      // no parameter entry
        {0,0,570013,0}, {0,0,0,0}
    };
    for(unsigned i=0;i<sizeof(groups)/sizeof(*groups);i++){
        int h=0,t=0,p=0;
        for(int j=0;j<3;j++){
            h|=groups[i][j]==FGGlassHeading;t|=groups[i][j]==FGGlassSwitch;p|=groups[i][j]==FGGlassAdjust;
        }
        if(fgGlassSection(h,t,p)!=groups[i][3])return -1;
        checks++;
    }
    if(fgLabelSlot(402,84,80,0,20).w || fgLabelSlot(402,84,80,40,110).h)return -2;
    checks+=2;
    const int widths[]={320,375,390,402,430,768};
    const int heights[]={30,44,49,56,64,83,96};
    for(int i=0;i<6;i++)for(int j=0;j<7;j++)for(int n=2;n<=8;n++)for(int k=0;k<n;k++){
        double w=widths[i], h=heights[j], slot=w/n;
        FGSlot s=fgLabelSlot(w,h,slot,slot*(k+0.5),h/2);
        if(s.x<0||s.y<0||s.x+s.w>w+1e-7||s.y+s.h>h+1e-7||s.w!=slot||s.h<=0)return -3;
        checks++;
    }
    return checks;
}
int main(void){return verifyGlassNavigation()==1482?0:1;}
