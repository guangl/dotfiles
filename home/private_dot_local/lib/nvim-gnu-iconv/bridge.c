#include <stddef.h>
extern void *libiconv_open(const char *,const char *);
extern int libiconv_close(void *);
extern size_t libiconv(void *,char **,size_t *,char **,size_t *);
void *iconv_open(const char *a,const char *b){return libiconv_open(a,b);}
int iconv_close(void *p){return libiconv_close(p);}
size_t iconv(void *p,char **a,size_t *b,char **c,size_t *d){return libiconv(p,a,b,c,d);}
