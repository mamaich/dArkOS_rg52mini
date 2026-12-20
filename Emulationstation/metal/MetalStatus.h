#pragma once
#include <fstream>
#include <string>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <unistd.h>
#include <cstdint>

namespace MetalStatus {
inline bool externalPower(){
 std::string state;
 std::ifstream("/sys/class/power_supply/battery/status")>>state;
 if(state=="Charging")return true;
 // Full and Not charging still have a plug. Avoid using percentage as a proxy.
 char online;
 for(auto path:{"/sys/class/power_supply/usb/online","/sys/class/power_supply/ac/online"})
  if((std::ifstream(path)>>online)&&online=='1')return true;
 return false;
}
inline bool bluetooth(){
 // Linux HCI UAPI. Read the integrated hci0, without invoking bluetoothctl
 // or confusing an unblocked rfkill switch with a powered controller.
 int fd=socket(AF_BLUETOOTH,SOCK_RAW|SOCK_CLOEXEC,1 /* BTPROTO_HCI */);
 if(fd<0)return false;
 struct Info {
  uint16_t dev_id;
  char name[8];
  uint8_t address[6];
  uint32_t flags;
  uint8_t unused[236];
 } info{};
 bool up=ioctl(fd,_IOR('H',211,int) /* HCIGETDEVINFO */,&info)==0 &&
         (info.flags&1u); // HCI_UP
 close(fd);
 return up;
}
}
