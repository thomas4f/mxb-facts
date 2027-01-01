// Runs the release's own mxb_launch.dli and mxb_launch.dlo together, outside the game, with a pretend controller and
// pretend bike data, and prints the throttle the game would get. The lab has no controller, so the ride in the real game
// (lab/results/mxb-launch-control-v9/ride) can't show this. Needs pad.c built as xinput1_4.dll beside it (rig.sh).
#include <windows.h>
#include <stdio.h>
#include <string.h>
#include <xinput.h>
#include "bike.h"  // SPluginsBikeData_t, cut from PiBoSo's mxb_api.h (rig.sh)
typedef struct { short axis[6]; short slider[6]; char button[32]; unsigned short pov[2]; char dial[8]; } Pad;  // the game's controller data, as lc_input.c declares it
static HMODULE dlo, dli;
static XINPUT_STATE *pad;
static int (*getData)(int, Pad *);
static void (*telemetry)(void *, int, float, float);
static void (*draw)(int, int *, void **, int *, void **);
static struct { SPluginsBikeData_t b; int last; } data;  // beta21g hands one number more than the header names (probe.txt)
#define d data.b
static FARPROC need(HMODULE m, const char *n) { FARPROC p = GetProcAddress(m, n); if (!p) { printf("no %s\n", n); exit(1); } return p; }
static void loadBoth(void) {
  dli = LoadLibraryA("plugins\\mxb_launch.dli"); dlo = LoadLibraryA("plugins\\mxb_launch.dlo");
  if (!dli || !dlo) { printf("load failed %lu\n", GetLastError()); exit(1); }
  getData = (void *)need(dli, "GetControllerData"); telemetry = (void *)need(dlo, "RunTelemetry"); draw = (void *)need(dlo, "Draw");
  printf("dli Startup %d, dlo Startup %d\n", ((int (*)(void))need(dli, "Startup"))(), ((int (*)(char *))need(dlo, "Startup"))((char *)""));
}
static void unloadBoth(void) { ((void (*)(void))need(dlo, "Shutdown"))(); ((void (*)(void))need(dli, "Shutdown"))(); FreeLibrary(dlo); FreeLibrary(dli); }
static Pad frame(void) {  // one game step: bike data to the plugin, a draw, then the controller read
  int n, s; void *q, *t; Pad p; telemetry(&data, sizeof data, 0, 0); draw(0, &n, &q, &s, &t); getData(7002, &p); Sleep(5); return p;
}
static int settle(void) { Pad p; for (int i = 0; i < 100; i++) p = frame(); return p.axis[5]; }
static void press(WORD b, int ms) {
  pad->Gamepad.wButtons = b; DWORD t = GetTickCount(); do frame(); while ((int)(GetTickCount() - t) < ms); pad->Gamepad.wButtons = 0; frame();
}
static void bike(int rpm, int gear, float kmh, float rearKmh, float clutch) {
  d.m_iRPM = rpm; d.m_iGear = gear; d.m_fSpeedometer = kmh / 3.6f; d.m_afWheelSpeed[0] = kmh / 3.6f; d.m_afWheelSpeed[1] = rearKmh / 3.6f;
  d.m_aiWheelMaterial[0] = d.m_aiWheelMaterial[1] = 1; d.m_fClutch = clutch;
}
static void show(const char *what) { printf("%-66s trigger %3d -> game gets %3d of 255\n", what, pad->Gamepad.bRightTrigger, settle()); }
static void spin(const char *setting) {
  char b[99]; int slip[] = { 0, 20, 40, 60, 100 };
  for (int i = 0; i < 5; i++) { bike(9000, 3, 40, 40 * (1 + slip[i] / 100.0f), 0); snprintf(b, 99, "%s, 40 km/h, 3rd gear, rear wheel %d%% faster", setting, slip[i]); show(b); }
}
int main(void) {
  setvbuf(stdout, 0, _IONBF, 0);
  HMODULE x = LoadLibraryA("xinput1_4.dll"); pad = (void *)need(x, "pad"); pad->Gamepad.bRightTrigger = 255;
  printf("== first start, the release's own mxb_launch.ini\n"); loadBoth();
  spin("TC off"); bike(13000, 1, 0, 0, 1); show("not armed, standstill, clutch in, 13,000 rpm");
  printf("== View held 0.7 s, once and again\n");
  press(XINPUT_GAMEPAD_BACK, 700); spin("TC1"); press(XINPUT_GAMEPAD_BACK, 700); spin("TC2");
  printf("== the game closed and started again, no button pressed\n"); unloadBoth(); loadBoth(); spin("(as saved)");
  printf("== left stick click at a standstill (RPM=8000)\n");
  bike(4000, 1, 0, 0, 1); settle(); press(XINPUT_GAMEPAD_LEFT_THUMB, 50);
  int r[] = { 7000, 7400, 7600, 7800, 8000, 9000 }; char b[99];
  for (int i = 0; i < 6; i++) { bike(r[i], 1, 0, 0, 1); snprintf(b, 99, "armed, clutch in, %d rpm", r[i]); show(b); }
  bike(9000, 1, 0, 0, 0); show("clutch let out, 9,000 rpm");
  printf("== View tapped: Mild\n"); press(XINPUT_GAMEPAD_BACK, 50); bike(9000, 3, 40, 40, 0);
  for (int t = 64; t <= 256; t += 64) { pad->Gamepad.bRightTrigger = t > 255 ? 255 : t; show("Mild, no wheel spin"); }
  unloadBoth();
  printf("== mxb_launch.ini afterwards\n"); FILE *f = fopen("plugins\\mxb_launch.ini", "r"); while (fgets(b, 99, f)) printf("%s", b);
  return 0;
}
