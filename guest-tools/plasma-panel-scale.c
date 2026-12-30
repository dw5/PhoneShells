/* Makes Plasma's panels reserve their real size when Qt scales them.
 *
 * KWin runs at scale 1 and QT_SCALE_FACTOR scales the windows (see phone-shell-session), but
 * LayerShellQt sends the space a panel reserves to KWin unscaled. A 24 unit status bar is then
 * drawn 72 pixels high and reserves 24, and covers the top of every app. Preloaded into plasmashell.
 *
 *   aarch64-linux-gnu-gcc -shared -fPIC -Os -s -o assets/libplasma-panel-scale.so guest-tools/plasma-panel-scale.c
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdlib.h>

/* void LayerShellQt::Window::setExclusiveZone(int) */
void _ZN12LayerShellQt6Window16setExclusiveZoneEi(void *window, int zone)
{
    static void (*original)(void *, int);
    if (!original)
        original = (void (*)(void *, int))dlsym(RTLD_NEXT, "_ZN12LayerShellQt6Window16setExclusiveZoneEi");
    const char *scale = getenv("QT_SCALE_FACTOR");
    if (zone > 0 && scale && atof(scale) > 1)
        zone = (int)(zone * atof(scale) + 0.5);
    if (original)
        original(window, zone);
}
