//  SuperTux
//  Copyright (C) 2021 A. Semphris <semphris@protonmail.com>
//
//  This program is free software: you can redistribute it and/or modify
//  it under the terms of the GNU General Public License as published by
//  the Free Software Foundation, either version 3 of the License, or
//  (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program.  If not, see <http://www.gnu.org/licenses/>.

#include "arcade_ui.h"
#include "control/mobile_controller.hpp"

#ifdef ENABLE_TOUCHSCREEN_SUPPORT

#include <string>

#include "SDL.h"
#include "control/sailfish.hpp"

#include "control/controller.hpp"
#include "math/vector.hpp"
#include "supertux/globals.hpp"
#include "supertux/gameconfig.hpp"
#include "video/drawing_context.hpp"
#include "video/surface.hpp"

MobileController::MobileController() :
  m_tex_pause(Surface::from_file("/images/engine/mobile/pause.png")),
  m_tex_jump(Surface::from_file("/images/engine/mobile/jump.png")),
  m_tex_action(Surface::from_file("/images/engine/mobile/action.png"))
{}

void MobileController::layout(int w,int h)
{
  // Keep the stick and both action buttons apart on narrow displays.
  const int scale=std::min(arcade_size(), w*100/408);
  const int margin=112*scale/100;
  pad.place(margin,h-margin,78*scale/100);
  buttons[0]={w-84*scale/100,h-86*scale/100,52*scale/100,AR_FIRE};
  buttons[1]={w-180*scale/100,h-143*scale/100,43*scale/100,ArcadePad::Action};
  buttons[3]=arcade_close(w,h);
  buttons[3].action=ArcadePad::Exit;
  buttons[2]={w-buttons[3].x,buttons[3].y,buttons[3].r,AR_PAUSE};
}

void MobileController::draw(DrawingContext& context)
{
  layout(context.get_width(),context.get_height());
  auto& canvas=context.color();
  if (!g_config->mobile_controls) {
    const auto& b=buttons[3];
    canvas.draw_filled_rect(Rectf(b.x-b.r,b.y-b.r,b.x+b.r,b.y+b.r),Color(.6f,.18f,.28f),float(b.r),1650);
    for(int i=-b.r/2;i<=b.r/2;i+=2)
      for(int sign:{-1,1})
        canvas.draw_filled_rect(Rectf(b.x+i-2,b.y+sign*i-2,b.x+i+2,b.y+sign*i+2),Color(1.f,1.f,1.f),0.f,1651);
    return;
  }
  pad.draw([&](int x,int y,int w,int h,int radius,int rgb){
    Color color(((rgb>>16)&255)/255.f,((rgb>>8)&255)/255.f,(rgb&255)/255.f,0.88f);
    canvas.draw_filled_rect(Rectf(x,y,x+w,y+h),color,float(radius),1650);
  }, buttons[3]);
  const SurfacePtr icons[]={m_tex_jump,m_tex_action,m_tex_pause};
  for(int i=0;i<3;i++){
    const auto& b=buttons[i];
    Rectf area(b.x-b.r,b.y-b.r,b.x+b.r,b.y+b.r);
    unsigned rgb=arcade_accent(i==2?ARC_PAUSE:ARC_FIRE);
    Color rim(((rgb>>16)&255)/255.f,((rgb>>8)&255)/255.f,(rgb&255)/255.f);
    canvas.draw_filled_rect(area,rim,float(b.r),1650);
    if (!(pad.held & b.action))
      canvas.draw_filled_rect(area.grown(-2.f),Color(.08f,.12f,.21f),float(b.r-2),1650);
    canvas.draw_surface_scaled(icons[i],i==2?area.grown(-8.f):area,1651);
  }
}

void MobileController::update()
{
  m_old_up = m_up;
  m_old_down = m_down;
  m_old_left = m_left;
  m_old_right = m_right;
  m_old_jump = m_jump;
  m_old_action = m_action;
  m_old_escape = m_escape;


  if (!g_config->mobile_controls) pad.cancel();
  int bits=pad.held | pad.pressed;
  m_up=bits & AR_UP;
  m_down=bits & AR_DOWN;
  m_left=bits & AR_LEFT;
  m_right=bits & AR_RIGHT;
  m_jump=bits & AR_FIRE;
  m_action=bits & ArcadePad::Action;
  m_escape=pad.pressed & AR_PAUSE;
  pad.pressed=0;
}

void
MobileController::apply(Controller& controller) const
{
  if (!g_config->mobile_controls)
    return;

  controller.set_control(Control::UP,     m_up     || (!m_old_up     && controller.hold(Control::UP)));
  controller.set_control(Control::DOWN,   m_down   || (!m_old_down   && controller.hold(Control::DOWN)));
  controller.set_control(Control::LEFT,   m_left   || (!m_old_left   && controller.hold(Control::LEFT)));
  controller.set_control(Control::RIGHT,  m_right  || (!m_old_right  && controller.hold(Control::RIGHT)));
  controller.set_control(Control::JUMP,   m_jump   || (!m_old_jump   && controller.hold(Control::JUMP)));
  controller.set_control(Control::ACTION, m_action || (!m_old_action && controller.hold(Control::ACTION)));
  controller.set_control(Control::ESCAPE, m_escape || (!m_old_escape && controller.hold(Control::ESCAPE)));
}

#endif
