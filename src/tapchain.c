/* DU5 5.93 footswitch chain hook.
 *
 * Ignores the HOLD FOR setting. In play mode:
 *   long press -> Tap Tempo screen
 *   long press again while Tap Tempo is open -> Tuner
 *   single footswitch press in Tuner -> stock exit to play
 */
#include <stdint.h>

typedef uint32_t (*fn_u32_u32)(uint32_t);
typedef uint32_t (*fn_u32_void)(void);

#define STOCK_HOLD   ((fn_u32_u32)0xC00ABD30u)
#define OVL_GET      ((fn_u32_u32)0xC00CCD6Cu)
#define CLOCK_MS     ((fn_u32_void)0xC00DEE20u)

#define HOLD_WORD   (*(volatile uint32_t *)0xC009D920u)
#define RAW_FSW     (*(volatile uint32_t *)0xC009DF88u)

#define VARS        0xC00F6000u
#define V_PHASE     (*(volatile uint32_t *)(VARS + 0u))
#define V_HOLD_T    (*(volatile uint32_t *)(VARS + 4u))
#define V_PREV_RAW  (*(volatile uint32_t *)(VARS + 8u))
#define V_CALLS     (*(volatile uint32_t *)(VARS + 12u))

#define PHASE_IDLE  0u
#define PHASE_TEMPO 1u
#define PHASE_TUNER 2u

uint32_t tapchain_hold(uint32_t event)
{
    uint32_t old_hold = HOLD_WORD;
    uint32_t state = OVL_GET(0u);
    uint32_t ret;

    V_CALLS++;
    if (state == 2u || state == 5u) {
        HOLD_WORD = 0u;                 /* stock opens Tuner */
        V_PHASE = PHASE_TUNER;
        V_HOLD_T = 0u;
    } else {
        HOLD_WORD = 1u;                 /* stock opens Tap Tempo */
        V_PHASE = PHASE_TEMPO;
        V_HOLD_T = CLOCK_MS();
    }
    ret = STOCK_HOLD(event);
    HOLD_WORD = old_hold;
    return ret;
}

void tapchain_service(void)
{
    uint32_t raw = RAW_FSW;

    V_CALLS++;
    if (raw != V_PREV_RAW) {
        V_PREV_RAW = raw;
        if (raw == 0u) V_PHASE = PHASE_IDLE;
    }
}
