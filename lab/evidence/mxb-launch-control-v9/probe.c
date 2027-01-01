// A small plugin that runs beside mxb_launch.dlo in the real game and writes down, once a second, the size of the bike data
// the game hands plugins and what mxb_launch.dlo leaves in its shared memory for its controller plugin (lc_common.h's layout).
#include <windows.h>
#include <stdio.h>
#include "bike.h"
typedef struct { volatile LONG armed, stopped; volatile float cut; volatile DWORD stamp, polled; volatile LONG soft, rpm, tc, thr; } Shared;
#define EXPORT __declspec(dllexport)
static FILE *f; static Shared *sh; static float most; static DWORD last; static int cutSteps, steps;
EXPORT char *GetModID(void) { return "mxbikes"; }
EXPORT int GetModDataVersion(void) { return 8; }
EXPORT int GetInterfaceVersion(void) { return 9; }
EXPORT int Startup(char *p) { f = fopen("plugins\\probe.log", "w"); return f ? 0 : -1; }  // 0: telemetry at the highest rate, 100 times a second
EXPORT void Shutdown(void) { if (f) fclose(f); }
EXPORT void RunTelemetry(void *p, int size, float t, float pos) {
  SPluginsBikeData_t *d = p;
  if (!sh) { HANDLE m = OpenFileMappingA(FILE_MAP_READ, FALSE, "Local\\MXB_LAUNCH"); if (m) sh = MapViewOfFile(m, FILE_MAP_READ, 0, 0, sizeof *sh); }
  steps++; if (sh && sh->cut > 0) cutSteps++; if (sh && sh->cut > most) most = sh->cut;
  if (GetTickCount() - last < 1000) return;
  last = GetTickCount();
  fprintf(f, "t %.1f s, data %d bytes (header's struct %d): speed %.0f km/h, wheels front %.0f rear %.0f km/h, gear %d, throttle %.2f; TC %ld, throttle cut now %.2f, most this second %.2f, cutting in %d of %d steps\n",
    t, size, (int)sizeof *d, d->m_fSpeedometer * 3.6f, d->m_afWheelSpeed[0] * 3.6f, d->m_afWheelSpeed[1] * 3.6f, d->m_iGear, d->m_fThrottle, sh ? sh->tc : -1, sh ? sh->cut : -1, most, cutSteps, steps);
  fflush(f); most = 0; cutSteps = steps = 0;
}
