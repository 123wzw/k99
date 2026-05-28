/*
 * HAL: Joystick Input Driver
 * Bridge between Idris2 FFI and analog joystick
 */

#ifndef IDRIS_HAL_JOYSTICK_H
#define IDRIS_HAL_JOYSTICK_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Initialize joystick pins */
void hal_joystick_init(void);

/* Read X axis: returns -1 (left), 0 (center), 1 (right) */
int hal_joystick_read_x(void);

/* Read Y axis: returns -1 (up), 0 (center), 1 (down) */
int hal_joystick_read_y(void);

/* Read fire button: returns 1 (pressed), 0 (not pressed) */
int hal_joystick_read_fire(void);

/* Delay in milliseconds */
void hal_delay_ms(int ms);

#ifdef __cplusplus
}
#endif

#endif /* IDRIS_HAL_JOYSTICK_H */
