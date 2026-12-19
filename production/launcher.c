#include <mach-o/dyld.h>
#include <limits.h>
#include <unistd.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
int main(int argc,char **argv){
    char exe[PATH_MAX],dir[PATH_MAX];
    uint32_t size=sizeof exe;
    if (_NSGetExecutablePath(exe,&size) || !realpath(exe,dir)) return 1;
    *strrchr(dir,'/')=0;
    if(chdir(dir)!=0) return 2;
    char **args=calloc((size_t)argc+3,sizeof(char*));
    args[0]="./Godot";
    args[1]="--main-pack";
    args[2]="../Resources/LastStop.pck";
    for(int i=1;i<argc;i++) args[i+2]=argv[i];
    execv(args[0],args);
    perror("LastStop");
    return 3;
}
