$ pdftotext -layout MaxHUD.pdf - | grep -nE 'credit|thanks|CAPS-LOCK|MaxHUD.ini|renamed|Documents|XInput|rumble_crashed|xinput_device|Logging|log was never|MX Bikes|GP Bikes|GPB|vc_redist|MaxStopRumble|licen|Licen|donat|Donat'
3:MaXHUD has been inspired by the great AdvancedHUD by random: I credit random for his
7:                   GP Bikes beta21              World Racing Series beta14
9:                    Kart Racing Pro             MX Bikes beta18
18:   ●   MaxHUD_GPB64.dlo                : plugin for GP Bikes
19:   ●   MaxHUD_MXB64.dlo                : plugin for MX Bikes
23:Copy the MaxHUD_data folder and the relevant .dlo file (e.g. MaxHUD_GPB64.dlo for GPB) to
25:    ● C:\Program Files\GP Bikes\gpbikes\plugins
28:    ● C:\Program Files\MX Bikes\plugins
30:The plugin creates a MaxHUD.ini file in the data directory corresponding to the game:
31:    ● C:\Users\<Your Windows Username>\Documents\PiBoSo\GP Bikes\
32:    ● C:\Users\<Your Windows Username>\Documents\PiBoSo\World Racing Series\
33:    ● C:\Users\<Your Windows Username>\Documents\PiBoSo\Kart Racing Pro\
34:    ● C:\Users\<Your Windows Username>\Documents\PiBoSo\MX Bikes\
38:     ● your existing MaxHUD.ini file MAY be replaced by a new one with default values. All the
40:        be kept, renamed to MaxHUD.ini.20130413_223000 (current date and time).
45:                   https://aka.ms/vs/16/release/vc_redist.x64.exe
56:    ●    Fuel                                         ●   Lean (GPB and MXB only)
63:When on the track, pressing CAPS-LOCK will show a menu that will allow to:
85:happens): your old MaxHUD.ini file will be renamed to MaxHUD.ini.YYYYMMDD-hhmmss.
115:helmet (thanks to TheFatController) GPB, KRP and WRS
116:use the same helmet (thanks to Juju).
325:GPB and MXB have an additional input showing the target lean
339:         traction control, anti wheeling and rev limiter). For GPB only.
341:         degrees, for the max value of the steering angle bar (in degrees). Only for GPB and
358:         one you use: typically, the joypad you use in its XInput variant.
382:Lean [GPB and MXB only]:
404:Enables rumble on rumble-capable XInput devices. Rumble can be driven by different
407:   ● For GPB and MXB only: front/rear wheel overrun or underrun. Overrun is how
423:   ●   xinput_device: cycles through the possible XInput devices. You have to select the
425:   ●   rumble_crashed: 0/1 to avoid/allow rumble when vehicle is crashed.
445:ECU [GPB only]:
534:     ●    Make it work for both GPB and WRS. Install procedure changed.
537:     ●    Fix WRS issues in Timing and Map widget (WRS has only 3 time sectors, GPB 4).
540:     ●    Fix Inputs widget bad labels (handbrake for GPB).
559:     ●    Better lap numbering (trying to match GPB/WRS numbering).
567:     ●    Updated for GP Bikes beta5.
586:     ●    Now working for MX Bikes too (no changes for other versions).
592:     ●    Update for GPB beta6/6b (no changes for MXB, KRP and WRS).
598:     ●    New helmet for MXB, thanks to TheFatController.
599:     ●    When pit limiter is used (GPB and WRS only), the gear indicator now turns into a ‘L’ and the input bar for throttle changes
604:     ●    Changes for WRS beta6 (no changes for GPB, KRP and MXB).
610:     ●    Added HUDRumble to enable rumble on XInput devices.
611:     ●    For GPB/MXB, HUDInputs now show the “lean input” and the steering angle.
615:     ●    Improved handling of settings file (MaxHUD.ini): sorry, but it will overwrite your current one (will have to re-configure
616:          everything). In the future, it will happen less often thanks to the improvements in this release.
617:     ●    Logging to MaxHUD.log is always now on (tiny file, no impact).
621:     ●    Fix bug: MaxHUD.log was never erased (hence growing over time). Now it’s erased at startup.
622:     ●    Fix bug: starting the game and exiting right after (i.e. without going to track) was messing up the MaxHUD.ini file (possible
633:     ●    Updated for GPB beta7.
639:     ●    Updates for WRS beta8 and GPB beta8 (no changes essentially).
665:     ●    Update to KRP beta15, WRS beta9, GPB beta9.
671:     ●    HUDSpeed showing throttle, brake and gear also in replays: now works in GPB (but gear not yet passed by KRP/ MXB).
677:     ●    Workaround for GPB/WRS bug (SessionState not going to in-progress after semaphore).
710:     ●    Changes for GPB beta11 and WRS beta11.
717:     ●    Show “Rumble if crashed” option in HUDRumbe only for GPB and MXB.
730:     ●    Updated for GPB beta 13.
731:     ●    New HUDECU: shows when TC, EB and AW kicks in (GPB only).
735:     ●    Files renamed to:
736:                ○   MaxHUD_GPB32.dlo
742:     ●    Updated for GPB beta14 and WRS beta13 (both are now x64).!
743:     ●    Files renamed to:
744:                ○   MaxHUD_GPB64.dlo
754:     ●    Try to prevent rumble staying on in some conditions (thanks to TFC for reporting).
758:     ●    Improved HUDECU (GPB only).
766:     ●    Changes for GPB beta16.
769:     ●    GPB only: option in HUDInputs to show either “throttle” or “engine throttle”: “throttle” is what comes out of your input
796:     ●   Changes for GPB beta19.
802:     ●   GPB only: ECU widget now also shows tyres temperatures (when bike allows it).
814:     ●   Updates for GPB beta20 (only, no changes for MXB, WRS and KRP).
819:         associate the right XInput device).
821:     ●   Minor updates for GPB beta21 (only, no changes for MXB, WRS and KRP). Nothing visible.
(exit 0)
