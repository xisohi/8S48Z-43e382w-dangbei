/* Minimal socket probe; args: [--fs] <name> [--raw] [msg...] */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <poll.h>
#include <errno.h>
#include <stddef.h>

static void dump(const char *tag, const char *p, int n) {
    printf("[%s] %d bytes:\n", tag, n);
    for (int i = 0; i < n; ) {
        printf("  %08x  ", i);
        for (int k = 0; k < 16 && i+k < n; k++) printf("%02x ", (unsigned char)p[i+k]);
        printf(" | ");
        for (int k = 0; k < 16 && i+k < n; k++) { unsigned char c=p[i+k]; printf("%c",(c>=32&&c<127)?c:'.'); }
        printf("\n"); i+=16;
    }
}

int main(int argc, char **argv) {
    int is_fs=0, use_nl=1, use_file=0;
    const char *name="coocaa_guard_ctrl_cmd", *file=NULL;
    char msg[512]; msg[0]=0;
    int ai=1;
    while(ai<argc && argv[ai][0]=='-'){
        if(!strcmp(argv[ai],"--fs")) is_fs=1;
        else if(!strcmp(argv[ai],"--raw")) use_nl=0;
        else if(!strcmp(argv[ai],"--file")){ use_file=1; file=argv[++ai]; }
        ai++;
    }
    if(ai<argc){ name=argv[ai++]; }
    if(use_file){
        FILE *f=fopen(file,"rb");
        if(!f){ printf("open file fail %s errno=%d\n",file,errno); return 3; }
        size_t n=fread(msg,1,sizeof(msg)-1,f); msg[n]=0; fclose(f);
        char *e=msg+n-1; while(e>=msg && (*e=='\n'||*e=='\r'||*e==' '||*e=='\t')){*e=0;e--;}
    } else {
        for(;ai<argc;ai++){ if(msg[0]) strcat(msg," "); strcat(msg,argv[ai]); }
    }

    int s=socket(AF_UNIX, SOCK_STREAM, 0);
    if(s<0){ printf("socket fail errno=%d\n",errno); return 1; }
    struct sockaddr_un sa; memset(&sa,0,sizeof(sa)); sa.sun_family=AF_UNIX;
    socklen_t alen;
    if(is_fs){ strncpy(sa.sun_path,name,sizeof(sa.sun_path)-1); alen=offsetof(struct sockaddr_un,sun_path)+strlen(name); }
    else { sa.sun_path[0]='\0'; strncpy(sa.sun_path+1,name,sizeof(sa.sun_path)-2);
           alen=offsetof(struct sockaddr_un,sun_path)+1+strlen(name); }

    if(connect(s,(struct sockaddr*)&sa,alen)<0){
        printf("connect(%s %s) fail errno=%d\n", is_fs?"fs":"abstract", name, errno);
        close(s); return 2;
    }
    printf("connected %s @%s\n", is_fs?"fs":"abstract", name);

    int mlen=(int)strlen(msg);
    if(use_nl&&mlen>0){ msg[mlen++]='\n'; msg[mlen]=0; }
    if(mlen>0){ int w=send(s,msg,mlen,0); printf("send %d bytes\n",w); }

    struct pollfd pfd; pfd.fd=s; pfd.events=POLLIN; pfd.revents=0;
    int r=poll(&pfd,1,3000); char buf[1024];
    if(r>0){ int n=recv(s,buf,sizeof(buf)-1,0);
        if(n>0){buf[n]=0; dump("recv",buf,n);} else printf("recv empty n=%d errno=%d\n",n,errno);
    } else if(r==0) printf("no reply 3s\n"); else printf("poll errno=%d\n",errno);
    close(s); return 0;
}
