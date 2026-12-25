#pragma once
#include "arcade.h"
#include <cmath>
#include <initializer_list>

// Fixed stick and captured contacts, in the game's logical coordinates.
struct ArcadePad {
    enum { Stick=0, Exit=64, Action=128 };
    ArcadeTouches fingers{};
    int dead=arcade_option("ARCADE_DEAD",25,5,50);
    int target=arcade_option("ARCADE_TARGET",150,100,175);
    int cx=0,cy=0,r=0,held=0,pressed=0;

    void cancel(){
        arcade_cancel(&fingers);
        held=pressed=0;
    }
    void place(int x,int y,int radius){
        if(cx!=x || cy!=y || r!=radius) cancel();
        cx=x; cy=y; r=radius;
    }
    void refresh(){
        int bits=0;
        for(int i=0;i<fingers.count;i++){
            const auto& f=fingers.items[i];
            bits |= f.role==Stick ? arcade_stick(f.x-cx,f.y-cy,r,dead) : f.role;
        }
        pressed |= bits & ~held;
        held=bits;
    }
    bool down(int64_t id,int x,int y,uint32_t now,const ArcadeButton* buttons,int count){
        int i=arcade_hit(buttons,count,x,y,target);
        if(i<0 && (abs(x-cx)>r*5/4 || abs(y-cy)>r*5/4)) return false;
        auto f=arcade_down(&fingers,id,x,y,now);
        if(f){
            f->role=i<0 ? Stick : buttons[i].action;
            refresh();
        }
        return true;
    }
    bool motion(int64_t id,int x,int y){
        if(!arcade_move(&fingers,id,x,y)) return false;
        refresh();
        return true;
    }
    bool up(int64_t id){
        if(arcade_up(&fingers,id)<0) return false;
        refresh();
        return true;
    }
    // Renderer callback draws a rectangle with optional corner radius.
    template<class Paint> void draw(Paint paint,const ArcadeButton& close) const {
        auto disc=[&](int x,int y,int radius,int color){
            paint(x-radius,y-radius,2*radius,2*radius,radius,color);
        };
        disc(cx,cy,r,0x25294b);
        int d=r*dead/100;
        paint(cx-d,cy-d,2*d,2*d,0,0x55587a);
        for(int i=0;i<4;i++){
            int u=i==0?-1:i==1?1:0, v=i==2?-1:i==3?1:0;
            int x=cx+u*r*3/4,y=cy+v*r*3/4;
            if(held&(1<<i)) disc(x,y,r/2,0x37cbaa);
            int k=r/6;
            paint(x-abs(u)*k-2,y-abs(v)*k-2,4+abs(u)*2*k,4+abs(v)*2*k,0,0xffffff);
            for(int j=0;j<=k;j+=2)
                for(int sign:{-1,1})
                    paint(x+u*(k-j)+v*j*sign-2,y+v*(k-j)+u*j*sign-2,4,4,0,0xffffff);
        }
        for(int i=0;i<fingers.count;i++){
            const auto& f=fingers.items[i];
            if(f.role!=Stick) continue;
            float dx=f.x-cx,dy=f.y-cy,dist=std::sqrt(dx*dx+dy*dy);
            float scale=dist>r?r/dist:1.f;
            disc(cx+dx*scale,cy+dy*scale,r/7,0xffffff);
        }
        disc(close.x,close.y,close.r,0x992d47);
        for(int j=-close.r/2;j<=close.r/2;j+=2)
            for(int sign:{-1,1}) paint(close.x+j-2,close.y+sign*j-2,5,5,0,0xffffff);
    }
};
