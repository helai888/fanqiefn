#include "../Metrics.h"
// Can be run as a native executable or through the exported function in a test library.
int verifyGlassMetrics(void){
    int checks=0;
    if(fgOption(-1,4,2)!=2||fgOption(4,4,2)!=2||fgOption(3,4,2)!=3)return -1;
    const double widths[]={18,38,48,52,64,78,92,120,225};
    const double heights[]={22,28,30,32,36,40,44,49,52,56,58};
    for(int i=0;i<9;++i)for(int j=0;j<11;++j)for(int m=0;m<=3;++m)for(int f=0;f<=30;f+=2){
        double prev=0;
        for(int s=0;s<3;++s){
            FGBox b=fgBox(widths[i],heights[j],m,s,f);
            if(b.icon<prev||b.icon>widths[i]||b.top<0||b.top+b.icon+b.gap+1.25*b.font>heights[j]+0.001)return -2;
            if((m==FGOriginal||m==FGText)!=(b.icon==0))return -3;
            if((m==FGOriginal||m==FGIcon)!=(b.font==0))return -4;
            prev=b.icon;checks++;
        }
    }
    return checks;
}
int main(void){return verifyGlassMetrics()==19008?0:1;}
