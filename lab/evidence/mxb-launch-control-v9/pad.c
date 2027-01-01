// A pretend controller for rig.c: an xinput1_4.dll whose first controller is whatever rig.c writes into "pad".
#include <windows.h>
#include <xinput.h>
__declspec(dllexport) XINPUT_STATE pad;
__declspec(dllexport) DWORD WINAPI XInputGetState(DWORD i, XINPUT_STATE *s) { if (i) return ERROR_DEVICE_NOT_CONNECTED; *s = pad; return ERROR_SUCCESS; }
