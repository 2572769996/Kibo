#include "kibo/frame_budget.hpp"
#include "kibo/features/esp_geometry.hpp"
#include <chrono>
#include <cmath>
#include <iostream>
#include <stdexcept>

void Check(bool value) {if (!value) throw std::runtime_error("frame work regression");}
int main() {
    using namespace std::chrono;
    kibo::FrameBudget zero(0);Check(!zero.Take());
    kibo::FrameBudget expired(24,microseconds{0});Check(expired.Take());Check(!expired.Take());
    int visited=0,slices=0;
    while (visited<10000) {
        kibo::FrameBudget budget(24,seconds{1});int steps=0;
        while (visited<10000 && budget.Take()) {++visited;++steps;}
        Check(steps<=24);++slices;
    }
    Check(visited==10000 && slices==417);
    kibo::esp::Matrix4 view{},projection{};
    view.v[0]=view.v[5]=view.v[15]=1;view.v[10]=-1;
    projection.v[0]=projection.v[5]=1;projection.v[11]=-1;
    auto p=kibo::esp::ProjectPoint({0,0,10},view,projection,1920,1080);
    Check(p.x==960 && p.y==540 && p.z==10);
    p=kibo::esp::ProjectPoint({5,5,10},view,projection,1920,1080);
    Check(p.x==1440 && p.y==810);
    view.v[12]=-5;
    p=kibo::esp::ProjectPoint({5,0,10},view,projection,1920,1080);
    Check(p.x==960 && p.y==540);
    p=kibo::esp::ProjectPoint({5,0,-10},view,projection,1920,1080);Check(p.z<0);
    p=kibo::esp::ProjectPoint({5,0,0},view,projection,1920,1080);Check(p.z<0);
    std::cout<<"frame budget and ESP projection regressions passed\n";
}
