#include <assert.h>
#include "../Original/FooterRules.h"
int main(void){
    assert(fnFooterExtent(0)==0 && fnFooterExtent(-5)==0);
    assert(fnFooterExtent(15.75)==15.75 && fnFooterExtent(390)==390);
    assert(fnFooterExtent(__builtin_nan(""))==0);
    assert(fnFooterExtent(__builtin_inf())==0 && fnFooterExtent(-__builtin_inf())==0);
}
